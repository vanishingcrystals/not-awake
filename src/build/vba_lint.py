#!/usr/bin/env python3
"""
Finds undeclared names and unbalanced blocks in the VBA source.

usage: vba_lint.py src/vba
"""
import os, re, sys, glob

BUILTINS = set("""
abs and any application array as asc ascw atn boolean byref byte byval call case cbool cbyte ccur cdate cdbl chr chr$ chrw choose cint
clng close collection const cos csng cstr currency cvar date debug declare dim dir do doevents double each else elseif empty end environ erase err
error exit explicit false filelen fix for format format$ freefile function get gosub goto if iif in input instr int integer is isarray isempty
isnumeric kill lbound lcase lcase$ left left$ len let lib like line lock long loop lset mid mid$ mkdir mod new next not nothing now null object on
open option or output preserve print private ptrsafe longptr public put randomize redim rem replace resume return right right$ rmdir rnd round rset
seek select set sgn sin single space space$ split sqr static step stop string string$ sub tan then timer to trim trim$ true type typename ubound ucase ucase$ until join vbkeyw vbkeya vbkeys vbkeyd
val variant vbbinarycompare vbcrlf vbdirectory vbexclamation vblf vbnullstring vbquestion vbyes vbyesno wend while with xor alias access write binary
thisworkbook activewindow worksheet worksheets range cells rows columns workbook mac vba7 win64 private optional date$ rgb sleep instrrev strconv
debug fileattr shell base64 exp log atn hex hex$ oct cdec err number description msgbox inputbox beep
""".split())
DECL_RE = re.compile(r'^\s*(?:(?:Public|Private|Global)\s+)?(?:Dim|Static|Const|Public|Private|Global)\s+(.*)$', re.I)
PROC_RE = re.compile(r'^\s*(?:Public\s+|Private\s+)?(?:Sub|Function|Property\s+(?:Get|Let|Set))\s+(\w+)\s*\((.*)\)', re.I)
DECLARE_RE = re.compile(r'^\s*(?:Public\s+|Private\s+)?Declare\s+(?:PtrSafe\s+)?(?:Sub|Function)\s+(\w+)', re.I)


def logical_lines(text):
    """physical lines -> logical lines (VBA ' _' continuations joined); keeps numbering of the first line"""
    out, buf, start = [], '', None
    for i, raw in enumerate(text.splitlines(), 1):
        l = strip_line(raw)
        if start is None:
            start = i
        if l.rstrip().endswith(' _'):
            buf += l.rstrip()[:-1] + ' '
            continue
        out.append((start, buf + l)); buf, start = '', None
    return out


def strip_line(l):
    out, q = [], False
    for ch in l:
        if ch == '"':
            q = not q; out.append(' '); continue
        if ch == "'" and not q:
            break
        out.append(' ' if q else ch)
    return re.sub(r'&H[0-9A-Fa-f]+&?', '0', ''.join(out))


def names_in_decl(rest):
    rest = re.sub(r'\([^)]*\)', '', rest)                     # array bounds
    names = []
    for part in rest.split(','):
        m = re.match(r'\s*(?:WithEvents\s+)?(\w+)', part)
        if m:
            names.append(m.group(1).lower())
    return names


def params(sig):
    out = []
    for p in sig.split(','):
        p = re.sub(r'=.*', '', p)
        p = re.sub(r'\b(Optional|ByVal|ByRef|ParamArray)\b', '', p, flags=re.I)
        m = re.match(r'\s*(\w+)', p)
        if m:
            out.append(m.group(1).lower())
    return out


def main(d):
    files = sorted(glob.glob(os.path.join(d, '*.bas')) + glob.glob(os.path.join(d, '*.cls')))
    files = [f for f in files if not f.endswith('modAPI_LO.bas')]
    globals_, modlevel, procs = set(), {}, {}
    for f in files:
        lines = logical_lines(open(f).read())
        mod, inproc = set(), False
        for _, l in lines:
            if PROC_RE.match(l):
                inproc = not re.search(r'\bEnd\s+(Sub|Function)\s*$', l, re.I)
                globals_.add(PROC_RE.match(l).group(1).lower())
                continue
            if re.match(r'^\s*End\s+(Sub|Function|Property)\b', l, re.I):
                inproc = False; continue
            m = DECLARE_RE.match(l)
            if m:
                globals_.add(m.group(1).lower()); continue
            if not inproc:
                m = DECL_RE.match(l)
                if m and not re.match(r'^\s*(Public|Private)\s+(Type|Enum|Sub|Function|Declare)\b', l, re.I):
                    ns = names_in_decl(m.group(1))
                    if re.match(r'^\s*(Public|Global)\b', l, re.I):
                        globals_.update(ns)
                    mod.update(ns)
        modlevel[f] = mod
    problems = 0
    for f in files:
        lines = logical_lines(open(f).read())
        stack, local, cur = [], set(), None
        for no, l in lines:
            t = l.strip()
            if not t:
                continue
            m = PROC_RE.match(l)
            if m:
                if re.search(r'\bEnd\s+(Sub|Function)\s*$', l, re.I):
                    continue                                   # one-line procedure
                cur = m.group(1); local = set(params(m.group(2))) | {cur.lower()}
                stack.append(('proc', no)); continue
            if re.match(r'^End\s+(Sub|Function|Property)\b', t, re.I):
                if not stack or stack[-1][0] != 'proc':
                    print(f'{os.path.basename(f)}:{no}: End Sub/Function without matching block {stack[-1:] }'); problems += 1
                else:
                    stack.pop()
                cur = None; continue
            if cur is None:
                continue
            ml = re.match(r'^\s*([A-Za-z_]\w*):(\s|$)', l)
            if ml and ml.group(1).lower() in globals_:
                print(f'{os.path.basename(f)}:{no}: "{ml.group(1)}:" at the start of a line is a LABEL in VBA, not a call')
                problems += 1
            m = DECL_RE.match(l)
            if m and re.match(r'^\s*(Dim|Static|Const)\b', l, re.I):
                local.update(names_in_decl(m.group(1)))
                body = re.sub(r'^\s*(Dim|Static|Const)\s+', '', l)
                # nothing else to check on a declaration line (except Const values)
                continue
            # block structure
            for stmt in t.split(': ') if not t.lower().startswith('if ') else [t]:
                s = stmt.strip().lower()
                if re.match(r'^if\b.*\bthen\s*$', s):
                    stack.append(('if', no))
                elif re.match(r'^end if\b', s):
                    if stack and stack[-1][0] == 'if': stack.pop()
                    else: print(f'{os.path.basename(f)}:{no}: End If without If'); problems += 1
                elif re.match(r'^for\b', s) and not re.search(r'\bnext\b', s):
                    stack.append(('for', no))
                elif re.match(r'^next\b', s):
                    if stack and stack[-1][0] == 'for': stack.pop()
                    else: print(f'{os.path.basename(f)}:{no}: Next without For'); problems += 1
                elif re.match(r'^do\b', s):
                    stack.append(('do', no))
                elif re.match(r'^loop\b', s):
                    if stack and stack[-1][0] == 'do': stack.pop()
                    else: print(f'{os.path.basename(f)}:{no}: Loop without Do'); problems += 1
                elif re.match(r'^select case\b', s):
                    stack.append(('select', no))
                elif re.match(r'^end select\b', s):
                    if stack and stack[-1][0] == 'select': stack.pop()
                    else: print(f'{os.path.basename(f)}:{no}: End Select without Select'); problems += 1
                elif re.match(r'^with\b', s):
                    stack.append(('with', no))
                elif re.match(r'^end with\b', s):
                    if stack and stack[-1][0] == 'with': stack.pop()
                    else: print(f'{os.path.basename(f)}:{no}: End With without With'); problems += 1
            # identifiers (not after a dot, not labels, not named args)
            known = BUILTINS | globals_ | modlevel[f] | local
            for mm in re.finditer(r'(?<![\.\w])([A-Za-z_]\w*)\$?(?!\s*:=)', l):
                w = mm.group(1).lower()
                if w in known or w.startswith('vb') or w.startswith('xl') or w.startswith('mso'):
                    continue
                if re.match(r'^\s*' + re.escape(mm.group(1)) + r':\s*$', l):   # label
                    continue
                if re.search(r'\bGoTo\s+' + re.escape(mm.group(1)) + r'\b', l, re.I):
                    continue
                print(f'{os.path.basename(f)}:{no}: undeclared? {mm.group(1)}   in {cur}:  {t[:90]}')
                problems += 1
        for kind, no in stack:
            print(f'{os.path.basename(f)}:{no}: unclosed {kind}'); problems += 1
    print('vba_lint:', problems, 'problem(s) in', len(files), 'files')
    return problems


if __name__ == '__main__':
    sys.exit(1 if main(sys.argv[1] if len(sys.argv) > 1 else 'src/vba') else 0)
