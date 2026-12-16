" Run from the repository root with fzf on PATH:
" vim -Nu NONE -n -i NONE -es -S test/finder.vim
set encoding=utf-8
syntax enable
execute 'set runtimepath^=' .. fnameescape(getcwd())
runtime plugin/poplar.vim
let g:poplar = {'showgit': 0}
let $FZF_DEFAULT_OPTS = ''
let $FZF_DEFAULT_OPTS_FILE = ''
let $FZF_DEFAULT_COMMAND = ''
let s:dir = tempname()
call mkdir(s:dir .. '/sub dir/deep', 'p')
let s:file = s:dir .. '/sub dir/deep/needle #1.txt'
call writefile(['selected'], s:file)
call writefile([], s:dir .. '/needle-other.txt')
let s:cwd = getcwd()
execute 'cd ' .. fnameescape(s:dir)

function! WaitFor(condition)
    for i in range(100)
        if a:condition()
            return
        endif
        sleep 30m
    endfor
    throw 'Timed out waiting for ' .. string(a:condition)
endfunction

try
    Poplar
    let s:windows = popup_list()
    let s:path = $PATH
    let $PATH = ''
    call feedkeys('/', 'xt')
    let $PATH = s:path
    call assert_equal(s:windows, popup_list())
    call assert_equal([], term_list())

    " Change root to the first directory, then search from the pins pane.
    call feedkeys('jcl/', 'xt')
    let s:buf = term_list()[0]
    call WaitFor({-> join(getbufline(s:buf, 1, '$')) =~ 'needle #1'})
    call assert_notmatch('needle-other', join(getbufline(s:buf, 1, '$')))
    call term_sendkeys(s:buf, "\<Esc>")
    call WaitFor({-> empty(term_list()) && popup_getpos(s:windows[0]).visible})
    call assert_equal(s:windows, popup_list())
    call assert_equal('', expand('%'))

    call feedkeys('h/', 'xt')
    let s:buf = term_list()[0]
    call term_sendkeys(s:buf, 'ndle')
    call WaitFor({-> join(getbufline(s:buf, 1, '$')) =~ 'ndle'})
    call term_sendkeys(s:buf, "\<CR>")
    call WaitFor({-> empty(popup_list())})
    call assert_equal('selected', getline(1))
    call assert_equal(s:dir, getcwd())
catch
    call add(v:errors, v:throwpoint .. ': ' .. v:exception)
finally
    execute 'cd ' .. fnameescape(s:cwd)
    call delete(s:dir, 'rf')
endtry
if !empty(v:errors)
    echomsg join(v:errors, "\n")
    cquit
endif
qa!
