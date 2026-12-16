vim9script

import './treewindow.vim' as TW
import './pinwindow.vim' as PW
import './util.vim' as util

export def Open(Exit: func(): bool)
    var exe = exepath('fzf')
    if exe == '' || !has('terminal')
        util.LogErr('File search requires fzf on PATH and Vim with +terminal.')
        return
    endif

    var tree = <TW.TreeWindow>g:poplar.tree_win
    var pins = <PW.PinWindow>g:poplar.pin_win
    var root = tree.GetRoot()
    var left = popup_getpos(tree.GetId())
    var right = popup_getpos(pins.GetId())
    var width = right.col + right.width - left.col - 2
    var height = left.height - 2
    var result = tempname()

    def Finish(status: number)
        var selection = filereadable(result) ? readfile(result) : []
        delete(result)
        if empty(popup_getpos(tree.GetId()))
            return
        endif
        popup_show(tree.GetId())
        popup_show(pins.GetId())
        if status == 0 && !empty(selection)
            var file = root .. '/' .. selection[-1]
            if filereadable(file)
                Exit()
                execute 'drop ' .. fnameescape(file)
            else
                util.LogErr($'Not a readable file: {file}')
            endif
        elseif status == 2
            util.LogErr('fzf failed. Check your fzf options.')
        endif
    enddef

    # Keep the interactive UI on the terminal and capture only stdout.
    var cmd = has('win32')
        ? 'cmd.exe /d /s /c ""%POPLAR_FZF%" --no-multi > "%POPLAR_RESULT%""'
        : ['/bin/sh', '-c', 'exec "$POPLAR_FZF" --no-multi > "$POPLAR_RESULT"']
    var buf = term_start(cmd, {
        cwd: root,
        env: {POPLAR_FZF: exe, POPLAR_RESULT: result},
        hidden: true,
        term_finish: 'close',
        term_rows: height,
        term_cols: width,
        exit_cb: (_, status) => timer_start(0, (_) => Finish(status)),
    })
    if buf <= 0
        util.LogErr('Could not start fzf.')
        return
    endif
    setbufvar(buf, '&bufhidden', 'wipe')
    popup_hide(tree.GetId())
    popup_hide(pins.GetId())
    popup_create(buf, {
        title: ' fzf ',
        line: left.line, col: left.col,
        minwidth: width, maxwidth: width,
        minheight: height, maxheight: height,
        border: [],
        zindex: g:poplar.dims.Z_WIN_INPUT,
    })
enddef
