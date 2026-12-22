#!/usr/bin/env python3
"""
Checks for errors that Excel reports and LibreOffice doesn't:
module-level declarations after a procedure, duplicate locals, too many line
continuations, Integer overflow in constants, ByRef type mismatches, Byte
arithmetic, reserved words, unclosed blocks.

usage: vba_rules.py file.bas ...
"""
import re, sys
RES = set('and as boolean byte byref byval call case const currency date declare dim do double each else elseif empty end enum eqv erase event exit '
          'false for friend function get global gosub goto if imp implements in input integer is let like long loop lset me mod new next not nothing null on '
          'option optional or paramarray preserve print private property ptrsafe public put raiseevent redim rem resume return rset seek select set single '
          'static step stop string sub then to true type typeof until variant wend while with withevents write xor name line open close width spc tab circle scale pset'.split())
OK_AS_MEMBER = {'line', 'width', 'name', 'tab', 'scale', 'circle', 'spc', 'pset'}


def strip(l):
    o = ''; q = False
    for c in l:
        if c == '"': q = not q; o += '"'; continue
        if c == "'" and not q: break
        o += ' ' if q else c
    return o


def logical(txt):
    buf = ''; n0 = 0; cont = 0
    for n, l in enumerate(txt.replace('\r', '').split('\n'), 1):
        s = strip(l).rstrip()
        if not buf: n0 = n; cont = 0
        if s.endswith(' _'): buf += s[:-1] + ' '; cont += 1; continue
        yield n0, (buf + s).strip(), cont, len(l); buf = ''


def decls(s):
    """names and types in a Dim-like list"""
    out = []; d = 0; cur = ''
    for c in s + ',':
        if c == ',' and d == 0:
            m = re.match(r'\s*(?:Optional\s+)?(ByVal\s+|ByRef\s+)?(?:ParamArray\s+)?(\w+)\s*(\([^)]*\))?\s*(?:As\s+(?:New\s+)?(\w+))?', cur)
            if m and m.group(2): out.append((m.group(2), (m.group(4) or 'Variant'), bool(m.group(3)), (m.group(1) or 'ByRef').strip()))
            cur = ''; continue
        d += (c == '(') - (c == ')'); cur += c
    return out


def main(files):
    errs = []; procs = {}; mods = {}; glob = {}
    for f in files:
        L = list(logical(open(f).read())); mods[f] = L; inside = False
        for n, s, *_ in L:
            m = re.match(r'(?:(Public|Private|Friend)\s+)?(?:Static\s+)?(Sub|Function|Property \w+)\s+(\w+)\s*\((.*)\)\s*(?:As\s+\w+(?:\(\))?)?\s*(?::.*)?$', s)
            if m and not re.search(r'\bDeclare\b', s):
                a = m.group(4) if ': ' not in m.group(4) else m.group(4).split(')')[0]
                procs[m.group(3).lower()] = decls(a); inside = True
            if re.match(r'End (Sub|Function|Property)', s) or re.search(r':\s*End (Sub|Function)', s): inside = False
            m = re.match(r'(Public|Private|Dim|Global)\s+(?:Const\s+)?(?!Declare|Sub|Function|Static|Enum|Type)(.*)', s)
            if m and not inside:
                for nm, ty, arr, _ in decls(m.group(2).split('=')[0] if 'Const' in s else m.group(2)): glob.setdefault(nm.lower(), (ty, arr))
    for f, L in mods.items():
        seen = False; loc = {}; inside = False; stack = []; saved = []
        E = lambda n, t: errs.append(f'{f}:{n}: {t}')
        for n, s, cont, ln in L:
            if cont > 24: E(n, f'{cont} line continuations')
            if ln > 1023: E(n, 'line too long')
            if s.startswith('#If') and inside: saved.append(dict(loc))
            if s.startswith('#Else') and saved: loc = dict(saved[-1])
            if s.startswith('#End') and saved: saved.pop()
            if not s or s.startswith('#') or s.startswith('Attribute') or s.startswith('Option'): continue
            m = re.match(r'(?:(?:Public|Private|Friend)\s+)?(?:Static\s+)?(Sub|Function)\s+(\w+)', s)
            if m and 'Declare' not in s:
                seen = inside = True; loc = {nm.lower(): (ty, arr) for nm, ty, arr, _ in procs[m.group(2).lower()]}
                if m.group(1) == 'Function': loc[m.group(2).lower()] = ('fn', False)
                if len(loc) < len(procs[m.group(2).lower()]): E(n, 'duplicate parameter')
            elif not inside:
                if seen: E(n, 'declaration after a procedure: ' + s[:60])
                continue
            if re.match(r'(Dim|Static|Const)\s', s):
                for nm, ty, arr, _ in decls(re.sub(r'^(Dim|Static|Const)\s+', '', s).split('=')[0]):
                    if nm.lower() in loc: E(n, f'"{nm}" declared twice')
                    if nm.lower() in RES - OK_AS_MEMBER: E(n, f'"{nm}" is a reserved word')
                    loc[nm.lower()] = (ty, arr)
            for m in re.finditer(r'(?<![\w.&#])(\d+)((?:\s*\*\s*\d+)+)(?![\w.&#])', s):
                p = 1
                for x in re.findall(r'\d+', m.group(0)): p *= int(x)
                if p > 32767: E(n, 'Integer overflow in ' + m.group(0))
            T = lambda x: loc.get(x.lower()) or glob.get(x.lower())
            for m in re.finditer(r'\b(\w+)(?:\([^()]*\))?\s*([*+])\s*(\w+)(?:\([^()]*\))?', s):
                a, b = T(m.group(1)), T(m.group(3))
                if a and b and a[0] == 'Byte' and b[0] == 'Byte': E(n, 'Byte arithmetic: ' + m.group(0))
            for m in re.finditer(r'(?:^|[^\w.])(\w+)(\(| )', s):
                pr = procs.get(m.group(1).lower())
                if not pr or m.group(1).lower() in loc and loc[m.group(1).lower()][0] != 'fn': continue
                if m.group(2) == ' ' and not re.match(r'\s*(.*:\s*|.*Then\s+|.*Else\s+)?' + m.group(1) + r'\s', s): continue
                rest = s[m.end():]; args = []; d = 0; cur = ''
                for c in rest:
                    if c == ')' and d == 0 and m.group(2) == '(': break
                    if c == ':' and d == 0: break
                    if c == ',' and d == 0: args.append(cur.strip()); cur = ''; continue
                    d += (c == '(') - (c == ')'); cur += c
                args.append(cur.strip())
                if len(args) > len(pr) and args != ['']: E(n, f'too many arguments to {m.group(1)}')
                for a, (nm, ty, arr, how) in zip(args, pr):
                    if how != 'ByRef' or ty == 'Variant': continue
                    v = re.match(r'(\w+)(\(.*\))?$', a)
                    if v and T(v.group(1)) and T(v.group(1))[0] not in (ty, 'fn'): E(n, f'ByRef {nm} As {ty} given {a} As {T(v.group(1))[0]}')
            # blocks
            for st in ([s] if re.match(r'(If|ElseIf|Case)\b', s) else [x.strip() for x in re.split(r':(?!=)', s)]):
                if re.match(r'If\b.*\bThen$', st): stack.append(('If', n))
                elif re.match(r'For\b', st): stack.append(('For', n))
                elif re.match(r'Do\b', st): stack.append(('Do', n))
                elif re.match(r'Select Case\b', st): stack.append(('Select', n))
                elif re.match(r'(Else|ElseIf\b.*)$', st):
                    if not stack or stack[-1][0] != 'If': E(n, 'Else without If')
                for pat, k in ((r'End If$', 'If'), (r'Next\b', 'For'), (r'Loop\b', 'Do'), (r'End Select$', 'Select')):
                    if re.match(pat, st):
                        if not stack or stack[-1][0] != k: E(n, f'{st} does not close anything')
                        else: stack.pop()
            if re.match(r'End (Sub|Function)$', s) or re.search(r':\s*End (Sub|Function)$', s):
                if stack: E(n, f'unclosed {stack[-1]}')
                inside = False; stack = []
    for e in errs: print(e)
    print(f'vba_rules: {len(files)} modules, {len(errs)} problems'); return len(errs)


if __name__ == '__main__': sys.exit(1 if main(sys.argv[1:]) else 0)
