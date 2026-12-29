--- Shared state and prompt builders for the opencode integration.
--- Kept separate from after/plugin/opencode.lua so the checkpoint goal and
--- prompt framing can be used and tested without starting a request.
local M = {}

local work_goal = nil

--- XML block helper. Borrowed from 99's prompt framing, kept intentionally small.
---@param tag string
---@param body string
---@return string
local function xml(tag, body) return string.format('<%s>\n%s\n</%s>', tag, body, tag) end

---@param blocks (string|nil)[]
---@return string
local function join_blocks(blocks)
  local out = {}
  -- Numeric loop instead of ipairs: the optional work context sits at index 1
  -- and is nil when no checkpoint goal is set, which would stop ipairs early
  -- and drop every remaining block (leaving an empty prompt).
  for i = 1, #blocks do
    local block = blocks[i]
    if block and block ~= '' then out[#out + 1] = block end
  end
  return table.concat(out, '\n\n')
end

---@param blocks string[]
---@return string
local function rules(blocks)
  local out = {}
  for _, rule in ipairs(blocks) do
    out[#out + 1] = xml('Rule', rule)
  end
  return table.concat(out, '\n')
end

--- Store the active checkpoint goal.
--- Accepts a string or a 99-style `{ description = ... }` table.
--- Passing nil or an empty string clears the goal.
---@param goal string|{ description?: string, goal?: string }|nil
---@return string|nil
function M.set_work(goal)
  if type(goal) == 'table' then goal = goal.description or goal.goal end
  if goal ~= nil then
    goal = vim.trim(tostring(goal))
    if goal == '' then goal = nil end
  end
  work_goal = goal
  vim.g.opencode_work_goal = goal or ''
  return work_goal
end

---@return string|nil
function M.get_work() return work_goal end

--- XML-framed checkpoint context prepended to search and vibe prompts.
---@return string|nil
function M.work_context()
  if not work_goal then return nil end
  return xml('Checkpoint', work_goal)
end

--- Search prompt: read-only repository scan returning quickfix locations.
---@param input string
---@return string
function M.search_prompt(input)
  return join_blocks({
    M.work_context(),
    xml(
      'Task',
      'Search this repository for code matching the <Prompt> below. This is a read-only task: do not modify any files.'
    ),
    xml(
      'Output',
      table.concat({
        'src/example.lua:42:7: handles the request validation',
        'src/other.lua:108:1: builds the parsed response',
      }, '\n')
    ),
    rules({
      'Return one location per line in exactly this format: relative/path:line:col: explanation',
      'Paths are relative to the repository root. Line and column numbers are 1-based.',
      'Use no markdown fences, bullet prefixes, headers, or commentary outside the locations.',
      'Keep each explanation on one line and prefer the most relevant locations.',
    }),
    xml('Prompt', input),
  })
end

--- Vibe prompt: read-only question/answer over the repository.
---@param input string
---@param file string
---@param line integer
---@return string
function M.vibe_prompt(input, file, line)
  local context = string.format('Current buffer: %s\nCursor line: %d', file, line)
  return join_blocks({
    M.work_context(),
    xml('Context', context),
    xml(
      'Task',
      'Answer the <Prompt> below using the repository as context. Do not modify files or run destructive commands.'
    ),
    rules({
      'Cite code as relative/path:line when referring to specific locations.',
      'Keep the response concise and direct.',
    }),
    xml('Prompt', input),
  })
end

--- Visual edit prompt: replace the selected code with raw replacement code.
---@param input string
---@param opts { file: string, range: string, selection: string, surrounding?: string }
---@return string
function M.visual_prompt(input, opts)
  local blocks = {
    xml('Task', 'Replace ONLY the code in <Selection> with code satisfying the <Prompt> below.'),
    table.concat({
      '<Location>',
      '  <File>' .. opts.file .. '</File>',
      '  <Range>' .. opts.range .. '</Range>',
      '</Location>',
    }, '\n'),
    xml('Selection', opts.selection),
  }
  if opts.surrounding and opts.surrounding ~= '' then
    blocks[#blocks + 1] = xml('SurroundingContext', opts.surrounding)
  end
  blocks[#blocks + 1] = xml('Prompt', input)
  blocks[#blocks + 1] = rules({
    'Return only the raw replacement code for the entire selection.',
    'Match the surrounding indentation and style.',
    'Do not use markdown fences or include explanations or commentary.',
  })
  return join_blocks(blocks)
end

return M
