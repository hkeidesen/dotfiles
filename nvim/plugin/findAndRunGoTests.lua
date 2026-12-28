-- plugin/findAndRunGoTests.lua

-- Module-level state for cancellation & debounce
local current_handle = nil
local debounce_timer = nil
local DEBOUNCE_MS = 1000

local function find_test_file(file)
  local test = file:match("_test%.go$") and file or file:gsub("%.go$", "_test.go")
  if vim.fn.filereadable(test) == 1 then
    return test
  end
end

local function test_pattern(file)
  local test = find_test_file(file)
  if not test then
    return
  end

  local source = table.concat(vim.fn.readfile(test), "\n")
  local ok, parser = pcall(vim.treesitter.get_string_parser, source, "go")
  if not ok or not parser then
    return -- Fall back to the package when the Go parser isn't installed.
  end

  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local names = {}
  for node in parser:parse()[1]:root():iter_children() do
    if node:type() == "function_declaration" then
      local field = node:field("name")[1]
      local name = field and vim.treesitter.get_node_text(field, source)
      if name and name ~= "TestMain"
        and (name:match("^Test%f[^a-z]") or name:match("^Example%f[^a-z]") or name:match("^Fuzz%f[^a-z]"))
      then
        local first, _, last = node:range()
        if file == test and first <= row and row <= last then
          return "^" .. name .. "$"
        end
        table.insert(names, name)
      end
    end
  end
  if #names > 0 then
    return "^(" .. table.concat(names, "|") .. ")$"
  end
end

local spinners = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }

local function run_relevant_go_test(file, pattern)
  if current_handle and not current_handle:is_closing() then
    current_handle:kill("sigkill")
  end
  current_handle = nil
  local handle
  local file_dir = vim.fn.fnamemodify(file, ":h")
  local total_tests, running_tests, failed_tests = 0, 0, 0
  local spinner_index = 1
  local build_failed = false
  local compilation_errors = {}
  local failed_test_names = {}
  local failing_package = nil
  local current_failing_test = nil
  local failure_output = {} -- map of test name -> {lines}
  local process_output_lines = {}
  local function update_spinner()
    if current_handle ~= handle then
      return
    end

    spinner_index = (spinner_index % #spinners) + 1
    vim.g.go_test_status = string.format(
      "%s Running... %d/%d | 🔥 %d failed",
      spinners[spinner_index],
      running_tests,
      total_tests,
      failed_tests
    )

    vim.schedule(function()
      vim.cmd("redrawstatus")
    end)

    vim.defer_fn(update_spinner, 100)
  end

  local function process_output(data)
    if not data then
      return
    end

    for line in data:gmatch("[^\r\n]+") do
      if #process_output_lines < 20 then
        table.insert(process_output_lines, line:sub(1, 1000))
      end
      -- Check for compilation errors (file:line:col: message)
      if line:match("%.go:%d+:%d+:") then
        build_failed = true
        table.insert(compilation_errors, line)
      end

      -- Check for build failed indicator + capture which package
      local bf_pkg = line:match("^FAIL%s+(%S+)%s+%[build failed%]")
      if bf_pkg then
        build_failed = true
        failing_package = bf_pkg
      elseif line:match("%[build failed%]") then
        build_failed = true
      end

      -- Go test output patterns (only count if no build failure)
      if not build_failed then
        local fail_name = line:match("^%s*%-%-%- FAIL:%s+(%S+)")
        if line:match("^=== RUN") then
          total_tests = total_tests + 1
          running_tests = running_tests + 1
          current_failing_test = nil
        elseif fail_name then
          failed_tests = failed_tests + 1
          table.insert(failed_test_names, fail_name)
          current_failing_test = fail_name
          failure_output[fail_name] = failure_output[fail_name] or {}
        elseif line:match("^%s*%-%-%- PASS") then
          running_tests = running_tests - 1
          current_failing_test = nil
        elseif current_failing_test then
          -- Indented lines after --- FAIL belong to the failing test
          local body = line:match("^%s+(.+)$")
          if body and #failure_output[current_failing_test] < 5 then
            table.insert(failure_output[current_failing_test], body)
          end
        end
      end
      -- No redrawstatus here — the spinner (100ms interval) picks up counter changes
    end
  end

  local function reader()
    local pending = ""
    return function(_, data)
      if not data then
        process_output(pending)
        pending = ""
        return
      end
      local chunk = pending .. data
      local last = chunk:match("^.*()\n") or 0
      pending = chunk:sub(last + 1)
      process_output(chunk:sub(1, last))
    end
  end

  local cmd = { "go", "test", "-v" }
  if pattern then
    vim.list_extend(cmd, { "-run", pattern })
  end
  table.insert(cmd, ".")
  local ok
  ok, handle = pcall(vim.system, cmd, {
    cwd = file_dir,
    text = true,
    stdout = reader(),
    stderr = reader(),
  }, function(result)
    vim.schedule(function()
      if current_handle ~= handle then
        return
      end
      current_handle = nil
      local code = result.code
      if build_failed then
        local err_count = #compilation_errors
        vim.g.go_test_status = string.format("🏗️ Build failed: %d error(s)", err_count)

        local lines = {}
        if failing_package then
          table.insert(lines, "📦 " .. failing_package)
        end
        local show = math.min(4, err_count)
        for i = 1, show do
          table.insert(lines, "• " .. compilation_errors[i])
        end
        if err_count > show then
          table.insert(lines, string.format("…and %d more", err_count - show))
        end
        if #lines == 0 then
          table.insert(lines, "Build failed (no diagnostic lines captured)")
        end

        Snacks.notify(table.concat(lines, "\n"), { level = "error", title = "Go build failed" })
      elseif failed_tests > 0 then
        vim.g.go_test_status = string.format("🔥 %d/%d failed", failed_tests, total_tests)

        local lines = {}
        local show_tests = math.min(3, #failed_test_names)
        for i = 1, show_tests do
          local name = failed_test_names[i]
          table.insert(lines, "✗ " .. name)
          local out = failure_output[name] or {}
          for j = 1, math.min(2, #out) do
            table.insert(lines, "    " .. out[j])
          end
        end
        if #failed_test_names > show_tests then
          table.insert(lines, string.format("…and %d more", #failed_test_names - show_tests))
        end

        Snacks.notify(table.concat(lines, "\n"), { level = "warn", title = "Go tests failed" })
      elseif code ~= 0 then
        vim.g.go_test_status = string.format("❌ Go test exited %d", code)
        local output = table.concat(process_output_lines, "\n")
        Snacks.notify(output ~= "" and output or "Go test failed without output", {
          level = "error",
          title = "Go test process failed",
        })
      elseif total_tests > 0 then
        vim.g.go_test_status = string.format("✅ %d/%d passed", total_tests, total_tests)
      else
        vim.g.go_test_status = "❌ No tests detected"
      end
      vim.cmd("redrawstatus")
    end)
  end)

  if not ok then
    vim.g.go_test_status = "❌ Cannot start go test"
    vim.cmd("redrawstatus")
    Snacks.notify(tostring(handle), { level = "error", title = "Go test process failed" })
    return
  end
  current_handle = handle
  update_spinner()
end

-- Augroup with clear=true so re-sourcing this file (lazy.nvim reload, :luafile,
-- accidental double-load) does not stack duplicate BufWritePost listeners —
-- previously, every extra registration triggered a parallel `go test` run and a
-- duplicate Snacks notification on save.
local augroup = vim.api.nvim_create_augroup("FindAndRunGoTests", { clear = true })

local function cancel_pending()
  if debounce_timer then
    debounce_timer:close()
    debounce_timer = nil
  end
end

vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = "go",
  callback = function(args)
    vim.api.nvim_buf_create_user_command(args.buf, "GoTest", function(opts)
      local file = vim.api.nvim_buf_get_name(args.buf)
      if vim.bo[args.buf].modified or vim.fn.filereadable(file) == 0 then
        vim.notify("Save the Go file before running tests", vim.log.levels.WARN)
        return
      end
      cancel_pending()
      run_relevant_go_test(file, not opts.bang and test_pattern(file))
    end, { bang = true, desc = "Run enclosing test or matching file tests (! for package)" })
    vim.b[args.buf].undo_ftplugin = (vim.b[args.buf].undo_ftplugin or "") .. " | delcommand -buffer GoTest"
  end,
})

-- Auto-run the saved file's package only when it has a matching test file.
vim.api.nvim_create_autocmd("BufWritePost", {
  group = augroup,
  pattern = "*.go",
  callback = function(args)
    local file = vim.api.nvim_buf_get_name(args.buf)
    cancel_pending()
    local timer = vim.uv.new_timer()
    debounce_timer = timer
    timer:start(DEBOUNCE_MS, 0, vim.schedule_wrap(function()
      if debounce_timer ~= timer then
        return
      end
      cancel_pending()
      if find_test_file(file) then
        run_relevant_go_test(file)
      else
        vim.g.go_test_status = "🚨 No matching test file"
        vim.cmd("redrawstatus")
      end
    end))
  end,
})

-- Clear test status when buffer changes
vim.api.nvim_create_autocmd("BufWinEnter", {
  group = augroup,
  pattern = "*.go",
  callback = function()
    pcall(function()
      -- Only clear if it's a real file
      if vim.bo.buftype == "" and vim.fn.filereadable(vim.fn.expand("%")) == 1 then
        vim.g.go_test_status = ""
        vim.cmd("redrawstatus")
      end
    end)
  end,
})
