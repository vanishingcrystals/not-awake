import sys, openpyxl
wb = openpyxl.load_workbook(sys.argv[1], read_only=True); o = open(sys.argv[2], 'w', encoding='utf-8', newline='\n')
for ws in wb.worksheets:
    o.write(ws.title + '\t1\t1\n')
    if ws.title in ('MANUAL', 'SCREEN', 'CHART'): continue
    for row in ws.iter_rows():
        for c in row:
            v = c.value
            if v is None: continue
            if isinstance(v, (int, float)): o.write(f'{ws.title}\t{c.row}\t{c.column}\tn\t{v}\n')
            else: o.write(f'{ws.title}\t{c.row}\t{c.column}\ts\t' + str(v).replace('\\', '\\\\').replace('\n', '\\n').replace('\r', '').replace('\t', '\\t') + '\n')
