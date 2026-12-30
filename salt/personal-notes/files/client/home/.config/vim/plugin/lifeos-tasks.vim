" SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>
"
" SPDX-License-Identifier: AGPL-3.0-or-later

" lifeos: the tasks of Backlog.md next to the notes. Every change goes
" through the backlog command, task files are never written here.
"
"   ,tt  the open tasks: in progress first, then by priority
"   ,tn  new task, from the capture or the line under the cursor
"   ,tb  the Kanban board
"
" In the list:
"   <CR> read the task     s  start          d  done
"   a    add to today      o  back to do     +  add a criterion
"   n    new task          r  refresh        q  close
"
" In a task:
"   x    check or uncheck the criterion under the cursor
"   q    back to the list

if exists('g:loaded_lifeos_tasks')
  finish
endif
let g:loaded_lifeos_tasks = 1

let s:ranks = {'high': 0, 'medium': 1, 'low': 2}

function! s:root() abort
  if exists('g:lifeos_root')
    return g:lifeos_root
  endif
  return isdirectory(expand('~/src/lifeos/main'))
        \ ? expand('~/src/lifeos/main') : expand('~/src/lifeos')
endfunction

function! s:error(text) abort
  redraw
  echohl ErrorMsg
  echomsg 'tasks: ' . substitute(trim(a:text), '\n\+', ' ', 'g')
  echohl None
endfunction

" Run backlog with a list of arguments. Return [worked, output].
function! s:backlog(args) abort
  let words = map(copy(a:args), 'shellescape(v:val)')
  let out = system('cd ' . shellescape(s:root()) . ' && backlog '
        \ . join(words) . ' 2>&1')
  if v:shell_error
    call s:error(out)
    return [0, out]
  endif
  return [1, out]
endfunction

function! s:json(args) abort
  let [worked, out] = s:backlog(a:args + ['--json'])
  if !worked
    return {}
  endif
  try
    return json_decode(out[max([stridx(out, '{'), 0]) :])
  catch
    call s:error('backlog gave no usable answer')
    return {}
  endtry
endfunction

function! s:rank(task) abort
  let priority = type(a:task.priority) == v:t_string ? a:task.priority : ''
  return (a:task.status ==# 'In Progress' ? 0 : 10)
        \ + get(s:ranks, tolower(priority), 3)
endfunction

function! s:compare(a, b) abort
  let diff = s:rank(a:a) - s:rank(a:b)
  return diff != 0 ? diff : get(a:a, 'ordinal', 0) - get(a:b, 'ordinal', 0)
endfunction

function! s:line(task) abort
  let priority = type(a:task.priority) == v:t_string ? a:task.priority : '-'
  let total = a:task.acceptanceCriteriaCount
  let done = total ? a:task.acceptanceCriteriaCompleted . '/' . total : ''
  let line = printf('%-9s %-7s %-5s %s', a:task.id, tolower(priority), done,
        \ a:task.title)
  if type(get(a:task, 'dueDate', v:null)) == v:t_string
    let line .= '  (due ' . a:task.dueDate . ')'
  endif
  return line . (a:task.isBlocked ? '  (blocked)' : '')
endfunction

function! s:fill() abort
  let data = s:json(['task', 'list', '--exclude-status', 'Done'])
  if empty(data)
    return
  endif
  let lines = [len(data.tasks) . ' open tasks.  <CR> read  s start  d done'
        \ . '  o to do  a today  + criterion  n new  r refresh  q close']
  let status = ''
  for task in sort(data.tasks, 's:compare')
    if task.status !=# status
      let status = task.status
      call extend(lines, ['', status])
    endif
    call add(lines, s:line(task))
  endfor
  setlocal modifiable
  silent %delete _
  call setline(1, lines)
  setlocal nomodifiable nomodified
endfunction

" Fill the list again and stay on the task ID.
function! s:refresh(id) abort
  let last = line('.')
  call s:fill()
  if empty(a:id) || !search('^' . a:id . ' ', 'cw')
    call cursor(max([last, 4]), 1)
  endif
endfunction

function! s:list() abort
  let id = s:id()
  if bufname('%') !=# 'lifeos://tasks'
    " The editorconfig plugin reports an error for a buffer without a name.
    silent! enew
    if !empty(bufname('%')) || &modified
      call s:error('save this file first')
      return
    endif
    setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted nowrap
    silent! file lifeos://tasks
    syntax match Identifier /^[A-Z]\+-[0-9.]\+/
    syntax match Title /^\(To Do\|In Progress\)$/
    syntax match WarningMsg /(blocked)$/
    syntax match Comment /\%1l.*/
    nnoremap <buffer> <silent> <nowait> <CR> :call <SID>read()<CR>
    nnoremap <buffer> <silent> <nowait> s :call <SID>status('In Progress')<CR>
    nnoremap <buffer> <silent> <nowait> o :call <SID>status('To Do')<CR>
    nnoremap <buffer> <silent> <nowait> d :call <SID>status('Done')<CR>
    nnoremap <buffer> <silent> <nowait> a :call <SID>today()<CR>
    nnoremap <buffer> <silent> <nowait> + :call <SID>criterion()<CR>
    nnoremap <buffer> <silent> <nowait> n :call <SID>new()<CR>
    nnoremap <buffer> <silent> <nowait> r :call <SID>refresh(<SID>id())<CR>
    nnoremap <buffer> <silent> <nowait> q :call <SID>close()<CR>
  endif
  call s:fill()
  call cursor(4, 1)
  if !empty(id)
    call search('^' . id . ' ', 'cw')
  endif
endfunction

" The only thing open: leave Vim, so that the window of the shortcut closes.
function! s:close() abort
  if len(getbufinfo({'buflisted': 1})) == 0
        \ || (len(getbufinfo({'buflisted': 1})) == 1
        \ && empty(getbufinfo({'buflisted': 1})[0].name)
        \ && !getbufinfo({'buflisted': 1})[0].changed)
    quit
  else
    bwipeout
  endif
endfunction

" The task of the line in the list, or of the task file that is open.
function! s:id() abort
  if bufname('%') ==# 'lifeos://tasks'
    return matchstr(getline('.'), '^[A-Z]\+-[0-9.]\+')
  endif
  return get(b:, 'lifeos_task', '')
endfunction

function! s:path(id) abort
  let data = s:json(['task', 'view', a:id])
  return empty(data) ? '' : s:root() . '/' . data.task.path
endfunction

function! s:read() abort
  let id = s:id()
  let path = empty(id) ? '' : s:path(id)
  if empty(path)
    return
  endif
  execute 'view' fnameescape(path)
  let b:lifeos_task = id
  setlocal nomodifiable autoread nobuflisted
  nnoremap <buffer> <silent> <nowait> x :call <SID>check()<CR>
  nnoremap <buffer> <silent> <nowait> q :LifeosTasks<CR>
endfunction

function! s:status(status) abort
  let id = s:id()
  if !empty(id) && s:backlog(['task', 'edit', id, '-s', a:status])[0]
    call s:refresh(id)
    redraw
    echo id . ': ' . a:status
  endif
endfunction

function! s:criterion() abort
  let id = s:id()
  if empty(id)
    return
  endif
  let text = trim(input(id . ', done when: '))
  if !empty(text) && s:backlog(['task', 'edit', id, '--ac', text])[0]
    call s:refresh(id)
  endif
endfunction

function! s:check() abort
  let found = matchlist(getline('.'), '^- \[\(.\)\] #\(\d\+\) ')
  if empty(found)
    return
  endif
  let list = search('<!-- DOD:BEGIN -->', 'bnW') ? 'dod' : 'ac'
  let flag = (found[1] ==# ' ' ? '--check-' : '--uncheck-') . list
  let id = b:lifeos_task
  if s:backlog(['task', 'edit', id, flag, found[2]])[0]
    let view = winsaveview()
    silent edit
    setlocal readonly nomodifiable
    call winrestview(view)
  endif
endfunction

" Add the task to today's note: below the MITs, otherwise at the end.
function! s:today() abort
  let id = s:id()
  let data = empty(id) ? {} : s:json(['task', 'view', id])
  if empty(data)
    return
  endif
  let file = s:root() . '/vimwiki/diary/' . strftime('%Y-%m-%d') . '.md'
  if getbufvar(bufnr('^' . file . '$'), '&modified', 0)
    call s:error('save today''s note first')
    return
  endif
  let lines = filereadable(file) ? readfile(file)
        \ : ['---', 'created: ' . strftime('%Y-%m-%d %H:%M'), 'type: daily',
        \    'device: ' . get(g:, 'lifeos_device', 'personal-notes'),
        \    '---', '']
  if match(lines, '|' . id . '\]\]') >= 0
    echo id . ' is already in today''s note'
    return
  endif
  let text = type(data.task.description) == v:t_string
        \ ? data.task.description : ''
  let goal = matchstr(text, 'G-\d\{4}-\d\+')
  let line = '- [ ] ' . (empty(goal) ? 'reactive' : goal) . ' :: '
        \ . data.task.title . ' -> [[../../' . data.task.path . '|'
        \ . id . ']]'
  let at = len(lines)
  let start = match(lines, '^## MITs')
  if start >= 0
    let end = match(lines, '^\(## \|---$\|\*\*Supporting\)', start + 1)
    let at = end < 0 ? len(lines) : end
    while at > start + 1 && lines[at - 1] =~# '^\s*$'
      let at -= 1
    endwhile
  endif
  call insert(lines, line, at)
  call mkdir(fnamemodify(file, ':h'), 'p')
  call writefile(lines, file)
  silent! checktime
  echo id . ' added to today''s note'
endfunction

" A new task. In a capture its text becomes the description, and the
" capture can go. Elsewhere the line under the cursor is the title.
function! s:new() abort
  let capture = ''
  let title = ''
  let text = ''
  if expand('%:p') =~# '/vimwiki/inbox/[^/]\+\.md$'
    let capture = expand('%:p')
    let body = getline(1, '$')
    if get(body, 0, '') ==# '---' && index(body, '---', 1) > 0
      let body = body[index(body, '---', 1) + 1 :]
    endif
    let text = trim(join(body, "\n"))
    let title = get(split(text, "\n"), 0, '')
  elseif bufname('%') !=# 'lifeos://tasks' && !exists('b:lifeos_task')
    let title = getline('.')
  endif
  let title = substitute(title, '^\s*\([-*#]\+\s\+\)\?\(\[.\]\s\+\)\?', '', '')
  let title = trim(input('Task: ', title))
  if empty(title)
    return
  endif
  let goal = toupper(trim(input('Goal, empty = reactive: ', 'G-'
        \ . strftime('%Y') . '-')))
  let args = ['task', 'create', title, '--plain']
  if goal =~# '^G-\d\{4}-\d\+$'
    let text = 'Advances ' . goal . '.' . (empty(text) ? '' : "\n\n" . text)
  else
    let args += ['-l', 'reactive']
  endif
  let [worked, out] = s:backlog(args + (empty(text) ? [] : ['-d', text]))
  if !worked
    return
  endif
  let id = matchstr(out, '[A-Z]\+-[0-9.]\+')
  if !empty(capture)
        \ && confirm(id . ' created. Delete the capture?', "&Yes\n&No", 1) == 1
    call delete(capture)
    bwipeout!
  endif
  if bufname('%') ==# 'lifeos://tasks'
    call s:refresh(id)
  endif
  redraw
  echo id . ' created'
endfunction

function! s:board() abort
  execute 'silent !cd' shellescape(s:root(), 1) '&& backlog board'
  redraw!
  if bufname('%') ==# 'lifeos://tasks'
    call s:refresh(s:id())
  endif
endfunction

command! -bar LifeosTasks call s:list()
command! -bar LifeosTaskNew call s:new()
command! -bar LifeosBoard call s:board()

nnoremap <silent> <Leader>tt :LifeosTasks<CR>
nnoremap <silent> <Leader>tn :LifeosTaskNew<CR>
nnoremap <silent> <Leader>tb :LifeosBoard<CR>
