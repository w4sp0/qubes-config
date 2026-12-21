" SPDX-FileCopyrightText: 2026 w4sp0
"
" SPDX-License-Identifier: AGPL-3.0-or-later

" lifeos: writing notes in personal-notes, the way CONVENTIONS.md says.
"
"   ,nn  new capture in the inbox, frontmatter filled in
"   ,nt  today's daily note
"   ,ni  the inbox, one line per capture: <CR> opens it, q closes
"   ,ns  sync now (the timer syncs every 15 minutes anyway)
"   ,ww  the wiki index; vimwiki's other keys work too (:help vimwiki)
"
" A capture or daily note you leave without writing anything is never
" saved. Packages load after plugin/, so the wiki set here replaces the one
" in the vimrc before vimwiki starts.

if exists('g:loaded_lifeos')
  finish
endif
let g:loaded_lifeos = 1

if !exists('g:lifeos_root')
  let g:lifeos_root = isdirectory(expand('~/src/lifeos/main'))
        \ ? expand('~/src/lifeos/main') : expand('~/src/lifeos')
endif
let g:lifeos_device = get(g:, 'lifeos_device', 'personal-notes')
let g:lifeos_dev = get(g:, 'lifeos_dev', 'pn')
let s:wiki = g:lifeos_root . '/vimwiki/'
let s:status = expand('~/.local/state/lifeos/status')

silent! packadd editorconfig

let g:vimwiki_global_ext = 0
let g:vimwiki_list = [{
      \ 'path': s:wiki,
      \ 'syntax': 'markdown',
      \ 'ext': '.md',
      \ 'diary_rel_path': 'diary/',
      \ 'links_space_char': '-',
      \ 'markdown_link_ext': 1,
      \ }]

" The frontmatter of a new file, then an empty line to write on.
function! s:frontmatter(id, type) abort
  return ['---']
        \ + (empty(a:id) ? [] : ['id: ' . a:id])
        \ + ['created: ' . strftime('%Y-%m-%d %H:%M'),
        \    'type: ' . a:type,
        \    'device: ' . g:lifeos_device,
        \    '---', '']
endfunction

" Fill a new buffer; it stays unmodified, so leaving it saves nothing.
function! s:start(id, type) abort
  call setline(1, s:frontmatter(a:id, a:type))
  let b:lifeos_head = line('$') - 1
  setlocal nomodified
  normal! G
endfunction

" A file left with nothing below the frontmatter is deleted.
function! s:tidy(buf) abort
  let head = getbufvar(a:buf, 'lifeos_head', 0)
  if head == 0 || !bufloaded(a:buf)
    return
  endif
  let body = getbufline(a:buf, head + 1, '$')
  if empty(filter(body, 'v:val =~# ''\S'''))
    let file = fnamemodify(bufname(a:buf), ':p')
    if filereadable(file)
      call delete(file)
    endif
  endif
endfunction

" A new ID each second: wait for the next one rather than reuse a file.
function! s:capture() abort
  while 1
    let id = strftime('%Y%m%d-%H%M%S') . '-' . g:lifeos_dev
    let file = s:wiki . 'inbox/' . id . '.md'
    if !filereadable(file) && !bufexists(file)
      break
    endif
    sleep 1
  endwhile
  call mkdir(fnamemodify(file, ':h'), 'p')
  execute 'edit' fnameescape(file)
  call s:start(id, 'capture')
  startinsert
endfunction

" First line of text below the frontmatter.
function! s:first_line(file) abort
  let lines = readfile(a:file, '', 40)
  let i = 0
  if get(lines, 0, '') ==# '---'
    let i = index(lines, '---', 1) + 1
  endif
  for line in lines[i :]
    if line =~# '\S'
      return line
    endif
  endfor
  return ''
endfunction

function! s:inbox() abort
  let files = reverse(sort(glob(s:wiki . 'inbox/*.md', 0, 1)))
  let lines = [len(files) . ' in the inbox, newest first.'
        \ . ' <CR> opens, q closes.', '']
  for file in files
    call add(lines, fnamemodify(file, ':t:r') . '  ' . s:first_line(file))
  endfor
  enew
  setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted
  call setline(1, lines)
  setlocal nomodifiable
  silent! file lifeos://inbox
  nnoremap <buffer> <silent> <CR> :call <SID>open()<CR>
  nnoremap <buffer> <silent> q :bwipeout<CR>
  call cursor(3, 1)
endfunction

function! s:open() abort
  let file = s:wiki . 'inbox/' . matchstr(getline('.'), '^\S\+') . '.md'
  if filereadable(file)
    execute 'edit' fnameescape(file)
  endif
endfunction

function! s:sync() abort
  silent! wall
  echo 'lifeos-sync ...'
  redraw
  call system('lifeos-sync')
  checktime
  redraw
  echo get(filereadable(s:status) ? readfile(s:status) : [], 0, '')
endfunction

augroup lifeos
  autocmd!
  execute 'autocmd BufNewFile' fnameescape(s:wiki) . 'diary/*.md'
        \ 'call s:start("", "daily")'
  execute 'autocmd BufWritePre' fnameescape(s:wiki) . '*'
        \ 'call mkdir(expand("<afile>:p:h"), "p")'
  autocmd BufUnload * call s:tidy(str2nr(expand('<abuf>')))
  autocmd VimLeavePre * call map(range(1, bufnr('$')), {_, b -> s:tidy(b)})
augroup END

command! -bar LifeosCapture call s:capture()
command! -bar LifeosInbox call s:inbox()
command! -bar LifeosSync call s:sync()

nnoremap <silent> <Leader>nn :LifeosCapture<CR>
nnoremap <silent> <Leader>nt :VimwikiMakeDiaryNote<CR>
nnoremap <silent> <Leader>ni :LifeosInbox<CR>
nnoremap <silent> <Leader>ns :LifeosSync<CR>
