import base64, struct, sys

data = open(sys.argv[1], "rb").read()
b64 = b"".join(line for line in data.splitlines() if not line.startswith(b"-----"))
raw = base64.b64decode(b64)

def read_str(buf, off):
    length = struct.unpack(">I", buf[off:off+4])[0]
    return buf[off+4:off+4+length], off+4+length

# Skip header ("openssh-key-v1\0"), cipher, kdf, kdfopts, numkeys, pubkey
off = 15
cipher, off = read_str(raw, off)
if cipher != b"none":
    sys.exit(f"Error: Key is encrypted with {cipher.decode()} (passphrase-protected).")

for _ in range(2): _, off = read_str(raw, off) # kdf, kdfopts
off += 4 # numkeys
_, off = read_str(raw, off) # pubkey
priv_blob, _ = read_str(raw, off)

# Inside unencrypted private section: checkints (8B), keytype, [curve], pubkey, application, flags (1B), key_handle
poff = 8
keytype, poff = read_str(priv_blob, poff)
if b"ed25519" not in keytype:
    _, poff = read_str(priv_blob, poff) # ecdsa curve (1 field, not 2)
_, poff = read_str(priv_blob, poff)     # pubkey
app, poff = read_str(priv_blob, poff)   # application (e.g., "ssh:")
flags = priv_blob[poff]

print(f"Key Type:        {keytype.decode()}")
print(f"Application:     {app.decode()}")
print(f"Flags Byte:      0x{flags:02x}")
print(f"Touch Required:  {bool(flags & 0x01)} (no-touch-required: {not bool(flags & 0x01)})")
print(f"PIN/UV Required: {bool(flags & 0x04)}")
