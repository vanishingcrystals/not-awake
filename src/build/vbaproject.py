"""
Writes vbaProject.bin (MS-OVBA in an MS-CFB container) from .bas and .cls files.
The compiled cache is left out, so Excel compiles the source when it opens the file.
"""
import struct, random, uuid

# MS-OVBA 2.4.1 compression
def _copy_token_help(decompressed_current, decompressed_chunk_start):
    difference = decompressed_current - decompressed_chunk_start
    bit_count = max((difference - 1).bit_length(), 4)
    length_mask = 0xFFFF >> bit_count
    offset_mask = (~length_mask) & 0xFFFF
    maximum_length = (0xFFFF >> bit_count) + 3
    return length_mask, offset_mask, bit_count, maximum_length


def _compress_chunk(data, start):
    """Compress one chunk (<=4096 bytes) starting at data[start]. Returns (bytes, end)."""
    end = min(start + 4096, len(data))
    out = bytearray()
    cur = start
    table = {}                      # 3-byte prefix -> list of positions (hash chains)

    def remember(p):
        if p + 3 <= end:
            table.setdefault(data[p:p + 3], []).append(p)

    while cur < end:
        flag_pos = len(out)
        out.append(0)
        flags = 0
        for bit in range(8):
            if cur >= end:
                break
            best_len, best_off = 0, 0
            length_mask, offset_mask, bit_count, max_len = _copy_token_help(cur, start)
            if cur + 3 <= end:
                for cand in reversed(table.get(data[cur:cur + 3], [])[-96:]):
                    l = 3
                    while cur + l < end and l < max_len and data[cand + l] == data[cur + l]:
                        l += 1
                    if l > best_len:
                        best_len, best_off = l, cur - cand
                        if l == max_len:
                            break
            if best_len >= 3:
                token = ((best_off - 1) << (16 - bit_count)) | (best_len - 3)
                out += struct.pack('<H', token)
                flags |= (1 << bit)
                for p in range(cur, cur + best_len):
                    remember(p)
                cur += best_len
            else:
                out.append(data[cur])
                remember(cur)
                cur += 1
        out[flag_pos] = flags
    return bytes(out), end


def ovba_compress(data: bytes) -> bytes:
    data = bytes(data)
    out = bytearray(b'\x01')
    pos = 0
    while pos < len(data):
        body, nxt = _compress_chunk(data, pos)
        raw_len = nxt - pos
        if raw_len == 4096 and len(body) > 4094:
            out += struct.pack('<H', 4095 | (0b011 << 12)) + data[pos:nxt]   # raw chunk
        else:
            assert len(body) <= 4096, 'incompressible tail chunk'
            out += struct.pack('<H', (len(body) + 2 - 3) | (0b011 << 12) | (1 << 15)) + body
        pos = nxt
    return bytes(out)


def ovba_decompress(buf: bytes) -> bytes:
    """Reference decompressor used for self-checks (spec 2.4.1.3)."""
    assert buf[0] == 1
    pos, out = 1, bytearray()
    while pos < len(buf):
        header = struct.unpack_from('<H', buf, pos)[0]
        size = (header & 0x0FFF) + 3
        compressed = header >> 15
        chunk_start = len(out)
        end = pos + size
        pos += 2
        if not compressed:
            out += buf[pos:pos + 4096]
            pos += 4096
            continue
        while pos < end:
            flags = buf[pos]; pos += 1
            for bit in range(8):
                if pos >= end:
                    break
                if flags & (1 << bit):
                    token = struct.unpack_from('<H', buf, pos)[0]; pos += 2
                    lm, om, bc, ml = _copy_token_help(len(out), chunk_start)
                    length = (token & lm) + 3
                    offset = ((token & om) >> (16 - bc)) + 1
                    src = len(out) - offset
                    for k in range(length):
                        out.append(out[src + k])
                else:
                    out.append(buf[pos]); pos += 1
    return bytes(out)


# MS-OVBA 2.4.3 data encryption (for CMG / DPB / GC)
def ovba_encrypt(data: bytes, project_id: str, seed=None) -> str:
    seed = random.randrange(256) if seed is None else seed
    version = 2
    proj_key = sum(project_id.encode('ascii')) & 0xFF
    version_enc = seed ^ version
    proj_key_enc = seed ^ proj_key
    out = bytearray([seed, version_enc, proj_key_enc])
    unenc1, enc1, enc2 = proj_key, proj_key_enc, version_enc
    for _ in range((seed & 6) // 2):
        temp = random.randrange(256)
        b = ((enc2 + unenc1) & 0xFF) ^ temp
        out.append(b)
        enc2, enc1, unenc1 = enc1, b, temp
    for byte in struct.pack('<I', len(data)) + data:
        b = ((enc2 + unenc1) & 0xFF) ^ byte
        out.append(b)
        enc2, enc1, unenc1 = enc1, b, byte
    return out.hex().upper()


def ovba_decrypt(hexstr: str):
    d = bytes.fromhex(hexstr)
    seed, version_enc, proj_key_enc = d[0], d[1], d[2]
    proj_key = seed ^ proj_key_enc
    unenc1, enc1, enc2 = proj_key, proj_key_enc, version_enc
    pos = 3
    for _ in range((seed & 6) // 2):
        b = d[pos]; pos += 1
        temp = ((enc2 + unenc1) & 0xFF) ^ b
        enc2, enc1, unenc1 = enc1, b, temp
    plain = bytearray()
    while pos < len(d):
        b = d[pos]; pos += 1
        p = ((enc2 + unenc1) & 0xFF) ^ b
        plain.append(p)
        enc2, enc1, unenc1 = enc1, b, p
    length = struct.unpack_from('<I', plain, 0)[0]
    return proj_key, (seed ^ version_enc), bytes(plain[4:4 + length])


# MS-CFB writer (version 3, 512-byte sectors)
FREESECT, ENDOFCHAIN, FATSECT, NOSTREAM = 0xFFFFFFFF, 0xFFFFFFFE, 0xFFFFFFFD, 0xFFFFFFFF


class _Node:
    def __init__(self, name, kind, data=b''):
        self.name, self.kind, self.data = name, kind, data      # kind: 1 storage, 2 stream, 5 root
        self.children = []
        self.left = self.right = self.child = NOSTREAM
        self.start, self.size, self.sid = ENDOFCHAIN, 0, None


def _cfb_key(name):
    return (len(name), name.upper())


def write_cfb(tree: dict) -> bytes:
    """tree: nested dict {name: bytes | dict}. Returns the compound file bytes."""
    root = _Node('Root Entry', 5)

    def build(node, d):
        for k, v in d.items():
            if isinstance(v, dict):
                c = _Node(k, 1); build(c, v)
            else:
                c = _Node(k, 2, bytes(v))
            node.children.append(c)
    build(root, tree)

    nodes = []
    def number(n):
        n.sid = len(nodes); nodes.append(n)
        for c in n.children:
            number(c)
    number(root)

    def balance(children):
        if not children:
            return NOSTREAM
        children = sorted(children, key=lambda c: _cfb_key(c.name))
        mid = len(children) // 2
        m = children[mid]
        m.left = balance(children[:mid])
        m.right = balance(children[mid + 1:])
        return m.sid
    for n in nodes:
        if n.kind in (1, 5):
            n.child = balance(n.children)

    # mini stream for small streams
    mini = bytearray(); minifat = []
    big = []
    for n in nodes:
        if n.kind != 2:
            continue
        n.size = len(n.data)
        if n.size == 0:
            n.start = ENDOFCHAIN
        elif n.size < 4096:
            nsec = (n.size + 63) // 64
            first = len(minifat)
            for i in range(nsec):
                minifat.append(first + i + 1 if i < nsec - 1 else ENDOFCHAIN)
            n.start = first
            mini += n.data + b'\x00' * (nsec * 64 - n.size)
        else:
            big.append(n)

    sectors = []          # list of 512-byte blocks
    fat = []

    def alloc(blob):
        nsec = max(1, (len(blob) + 511) // 512)
        first = len(sectors)
        for i in range(nsec):
            sectors.append(blob[i * 512:(i + 1) * 512].ljust(512, b'\x00'))
            fat.append(first + i + 1 if i < nsec - 1 else ENDOFCHAIN)
        return first

    for n in big:
        n.start = alloc(n.data)
    if mini:
        root.start = alloc(bytes(mini)); root.size = len(mini)
    else:
        root.start = ENDOFCHAIN; root.size = 0
    if minifat:
        mf = b''.join(struct.pack('<I', x) for x in minifat)
        mf += struct.pack('<I', FREESECT) * ((-len(minifat)) % 128)
        minifat_start = alloc(mf); minifat_count = len(mf) // 512
    else:
        minifat_start, minifat_count = ENDOFCHAIN, 0

    def dir_entry(n):
        if n is None:
            return (b'\x00' * 64 + struct.pack('<HBB', 0, 0, 0) +
                    struct.pack('<III', NOSTREAM, NOSTREAM, NOSTREAM) + b'\x00' * 16 +
                    struct.pack('<I', 0) + b'\x00' * 16 + struct.pack('<IQ', 0, 0))
        nm = n.name.encode('utf-16-le')
        assert len(nm) <= 62, n.name
        return (nm.ljust(64, b'\x00') + struct.pack('<HBB', len(nm) + 2, n.kind, 1) +
                struct.pack('<III', n.left, n.right, n.child) + b'\x00' * 16 +
                struct.pack('<I', 0) + b'\x00' * 16 +
                struct.pack('<IQ', n.start if n.kind != 1 else 0, n.size if n.kind != 1 else 0))
    ents = [dir_entry(n) for n in nodes]
    while len(ents) % 4:
        ents.append(dir_entry(None))
    dir_start = alloc(b''.join(ents))

    # FAT sectors (iterate until stable)
    nfat = 1
    while True:
        total = len(sectors) + nfat
        if (total + 127) // 128 <= nfat:
            break
        nfat += 1
    assert nfat <= 109, 'file too large for header DIFAT'
    fat_first = len(sectors)
    for i in range(nfat):
        fat.append(FATSECT)
    fat += [FREESECT] * (nfat * 128 - len(fat))
    fatbytes = b''.join(struct.pack('<I', x) for x in fat)
    for i in range(nfat):
        sectors.append(fatbytes[i * 512:(i + 1) * 512])

    difat = [fat_first + i for i in range(nfat)] + [FREESECT] * (109 - nfat)
    header = (b'\xD0\xCF\x11\xE0\xA1\xB1\x1A\xE1' + b'\x00' * 16 +
              struct.pack('<HHHHH', 0x003E, 0x0003, 0xFFFE, 9, 6) + b'\x00' * 6 +
              struct.pack('<IIIIIIIII', 0, nfat, dir_start, 0, 4096,
                          minifat_start, minifat_count, ENDOFCHAIN, 0) +
              b''.join(struct.pack('<I', x) for x in difat))
    assert len(header) == 512
    return header + b''.join(sectors)


# VBA project assembly
STDOLE_LIBID = r'*\G{00020430-0000-0000-C000-000000000046}#2.0#0#C:\Windows\System32\stdole2.tlb#OLE Automation'
DOC_ATTRS = {
    'workbook': '0{00020819-0000-0000-C000-000000000046}',
    'sheet': '0{00020820-0000-0000-C000-000000000046}',
}


def _rec(rid, payload):
    return struct.pack('<HI', rid, len(payload)) + payload


def module_source(name, kind, body):
    """kind: 'std' | 'workbook' | 'sheet' | 'class'"""
    lines = [f'Attribute VB_Name = "{name}"']
    if kind in DOC_ATTRS:
        lines += [f'Attribute VB_Base = "{DOC_ATTRS[kind]}"',
                  'Attribute VB_GlobalNameSpace = False',
                  'Attribute VB_Creatable = False',
                  'Attribute VB_PredeclaredId = True',
                  'Attribute VB_Exposed = True',
                  'Attribute VB_TemplateDerived = False',
                  'Attribute VB_Customizable = True']
    elif kind == 'class':
        lines += ['Attribute VB_GlobalNameSpace = False',
                  'Attribute VB_Creatable = False',
                  'Attribute VB_PredeclaredId = False',
                  'Attribute VB_Exposed = False']
    text = '\r\n'.join(lines) + '\r\n' + body.replace('\r\n', '\n').replace('\n', '\r\n')
    if not text.endswith('\r\n'):
        text += '\r\n'
    return text.encode('cp1252')


def build_vba_project(modules, project_name='VBAProject', codepage=1252):
    """modules: list of (name, kind, body_text). Returns vbaProject.bin bytes."""
    project_id = '{' + str(uuid.uuid4()).upper() + '}'
    enc = 'cp1252'
    # dir stream
    d = bytearray()
    d += _rec(0x0001, struct.pack('<I', 1))                 # SysKind win32
    d += _rec(0x0002, struct.pack('<I', 0x409))             # LCID
    d += _rec(0x0014, struct.pack('<I', 0x409))             # LCID invoke
    d += _rec(0x0003, struct.pack('<H', codepage))          # code page
    d += _rec(0x0004, project_name.encode(enc))             # name
    d += _rec(0x0005, b'') + _rec(0x0040, b'')              # docstring + unicode
    d += _rec(0x0006, b'') + _rec(0x003D, b'')              # help file 1 + 2
    d += _rec(0x0007, struct.pack('<I', 0))                 # help context
    d += _rec(0x0008, struct.pack('<I', 0))                 # lib flags
    d += struct.pack('<HIIH', 0x0009, 4, 1, 0)              # version (reserved=4, major, minor)
    d += _rec(0x000C, b'') + _rec(0x003C, b'')              # constants + unicode
    # reference: stdole
    rn = b'stdole'
    d += _rec(0x0016, rn) + _rec(0x003E, 'stdole'.encode('utf-16-le'))
    lib = STDOLE_LIBID.encode(enc)
    reg = struct.pack('<I', len(lib)) + lib + struct.pack('<IH', 0, 0)
    d += _rec(0x000D, reg)
    # modules
    d += _rec(0x000F, struct.pack('<H', len(modules)))
    d += _rec(0x0013, struct.pack('<H', 0xFFFF))
    streams = {}
    for name, kind, body in modules:
        nb, nu = name.encode(enc), name.encode('utf-16-le')
        d += _rec(0x0019, nb) + _rec(0x0047, nu)
        d += _rec(0x001A, nb) + _rec(0x0032, nu)
        d += _rec(0x001C, b'') + _rec(0x0048, b'')
        d += _rec(0x0031, struct.pack('<I', 0))
        d += _rec(0x001E, struct.pack('<I', 0))
        d += _rec(0x002C, struct.pack('<H', 0xFFFF))
        d += struct.pack('<HI', 0x0021 if kind == 'std' else 0x0022, 0)
        d += struct.pack('<HI', 0x002B, 0)
        streams[name] = ovba_compress(module_source(name, kind, body))
    d += struct.pack('<HI', 0x0010, 0)

    # PROJECT stream
    lines = [f'ID="{project_id}"']
    for name, kind, _ in modules:
        if kind in DOC_ATTRS:
            lines.append(f'Document={name}/&H00000000')
        elif kind == 'class':
            lines.append(f'Class={name}')
        else:
            lines.append(f'Module={name}')
    lines += [f'Name="{project_name}"', 'HelpContextID="0"', 'VersionCompatible32="393222000"',
              f'CMG="{ovba_encrypt(bytes(4), project_id)}"',
              f'DPB="{ovba_encrypt(bytes(1), project_id)}"',
              f'GC="{ovba_encrypt(bytes([0xFF]), project_id)}"',
              '', '[Host Extender Info]',
              '&H00000001={3832D640-CF90-11CF-8E43-00A0C911005A};VBE;&H00000000',
              '', '[Workspace]']
    for name, kind, _ in modules:
        lines.append(f'{name}=0, 0, 0, 0, C')
    project = ('\r\n'.join(lines) + '\r\n').encode(enc)

    # PROJECTwm
    wm = bytearray()
    for name, _, _ in modules:
        wm += name.encode(enc) + b'\x00' + name.encode('utf-16-le') + b'\x00\x00'
    wm += b'\x00\x00'

    vba = {'dir': ovba_compress(bytes(d)), '_VBA_PROJECT': b'\xCC\x61\xFF\xFF\x00\x00\x00'}
    vba.update(streams)
    return write_cfb({'VBA': vba, 'PROJECT': project, 'PROJECTwm': bytes(wm)})


if __name__ == '__main__':
    import sys
    # self test
    sample = (b'Attribute VB_Name = "x"\r\n' + b'Sub A()\r\n  Debug.Print 1\r\nEnd Sub\r\n' * 400)
    assert ovba_decompress(ovba_compress(sample)) == sample
    rnd = bytes(random.randrange(256) for _ in range(10000))
    assert ovba_decompress(ovba_compress(rnd)) == rnd
    pid = '{6D0691F6-37C8-4171-9B1B-638CE021AD5F}'
    print('DVZ CMG ->', ovba_decrypt('A9AB677D6B7D6B7D6B7D6B'))
    print('DVZ GC  ->', ovba_decrypt('2D2FE33F6700680068FF'))
    e = ovba_encrypt(b'\xff', pid)
    print('roundtrip GC', ovba_decrypt(e), 'expect key', hex(sum(pid.encode()) & 0xFF))
    print('self-test ok')
