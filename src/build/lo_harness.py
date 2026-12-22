#!/usr/bin/python3
"""
Opens the workbook in headless LibreOffice, runs macros and prints the result.
Run it with the system Python (needs uno).

usage: lo_harness.py book.xlsm Module.Macro [...] [--save out.xlsm]
       [--png out.png --sheet NAME --range A1:Z9]
"""
import sys, os, time, subprocess, uno, argparse
from com.sun.star.beans import PropertyValue


def prop(n, v):
    p = PropertyValue(); p.Name = n; p.Value = v; return p


def connect(port=2202):
    prof = os.path.join(os.environ.get('TMPDIR', '/tmp'), 'na_lo_profile')
    proc = subprocess.Popen(['soffice', '--headless', '--invisible', '--norestore', '--nologo',
                             f'-env:UserInstallation=file://{prof}',
                             f'--accept=socket,host=localhost,port={port};urp;'],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    local = uno.getComponentContext()
    resolver = local.ServiceManager.createInstanceWithContext('com.sun.star.bridge.UnoUrlResolver', local)
    for _ in range(60):
        try:
            ctx = resolver.resolve(f'uno:socket,host=localhost,port={port};urp;StarOffice.ComponentContext')
            return proc, ctx
        except Exception:
            time.sleep(0.5)
    raise RuntimeError('soffice did not start')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('book'); ap.add_argument('macros', nargs='*')
    ap.add_argument('--png'); ap.add_argument('--sheet'); ap.add_argument('--range')
    ap.add_argument('--save'); ap.add_argument('--saveeach'); ap.add_argument('--lib', default='VBAProject')
    a = ap.parse_args()
    proc, ctx = connect()
    smgr = ctx.ServiceManager
    desktop = smgr.createInstanceWithContext('com.sun.star.frame.Desktop', ctx)
    url = uno.systemPathToFileUrl(os.path.abspath(a.book))
    doc = desktop.loadComponentFromURL(url, '_blank', 0, (prop('MacroExecutionMode', 4), prop('Hidden', False)))
    libs = doc.BasicLibraries
    print('basic libraries:', libs.getElementNames())
    for ln in libs.getElementNames():
        lib = libs.getByName(ln)
        print(' ', ln, '->', lib.getElementNames())
    sp = doc.getScriptProvider()
    rc = 0
    for m in a.macros:
        t = time.time()
        try:
            name, _, arg = m.partition(':')
            s = sp.getScript(f'vnd.sun.star.script:{a.lib}.{name}?language=Basic&location=document')
            r = s.invoke((arg,) if arg else (), (), ())
            print(f'[ok] {m} -> {r[0]!r}  ({time.time()-t:.2f}s)')
            if a.saveeach:
                os.makedirs(a.saveeach, exist_ok=True)
                tag = (arg or name).replace('/', '_')
                doc.storeToURL(uno.systemPathToFileUrl(os.path.abspath(os.path.join(a.saveeach, tag + '.xlsx'))),
                               (prop('FilterName', 'Calc MS Excel 2007 XML'),))
        except Exception as e:
            rc = 1
            print(f'[FAIL] {m}: {e}')
    if a.png:
        sheets = doc.Sheets
        sh = sheets.getByName(a.sheet)
        ctrl = doc.CurrentController
        ctrl.setActiveSheet(sh)
        rng = sh.getCellRangeByName(a.range)
        flt = smgr.createInstanceWithContext('com.sun.star.drawing.GraphicExportFilter', ctx)
        # export via PDF of selection is unreliable headless; use png of range through draw page
        filt = (prop('FilterName', 'calc_png_Export'), prop('Selection', rng))
        doc.storeToURL(uno.systemPathToFileUrl(os.path.abspath(a.png)), filt)
        print('png written', a.png)
    if a.save:
        doc.storeToURL(uno.systemPathToFileUrl(os.path.abspath(a.save)), (prop('FilterName', 'Calc MS Excel 2007 VBA XML'),))
    doc.close(True)
    try:
        desktop.terminate()
    except Exception:
        pass
    proc.wait(timeout=30)
    sys.exit(rc)


if __name__ == '__main__':
    main()
