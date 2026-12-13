## Ekranın Küçük Görünmesi ve Pilin Çentikte Kalması (ADT `@2x` Profili)

### Sorun
`tulip-mixed.adt` içindeki ekran profili iPhone X (`1125×2436`, `@3x`, `artwork-device-subtype=2436`, `display-corner-radius=117`) değerlerinde kaldığında, iOS arayüzü tulip ekranında fazla küçük ölçeklenir ve durum çubuğundaki pil/saat ikonları çentiğin içine taşar.

### Çözüm
`tulip-mixed.adt` içindeki ilgili 6 ADT özelliğini iPhone XR/11 (`828×1792`, `@2x`) profiline çekmek gerekiyor:

| ADT Yolu | Hatalı (`@3x`) | Doğru (`@2x`) |
|---|---|---|
| `/device-tree/arm-io/disp0:canvas-width` | `1125` (`0x465`) | **`828`** (`0x33c`) |
| `/device-tree/arm-io/disp0:canvas-height` | `2436` (`0x984`) | **`1792`** (`0x700`) |
| `/device-tree/chosen:display-scale` | `3` | **`2`** |
| `/device-tree/chosen:display-corner-radius` | `117` (`0x75`) | **silinmeli** |
| `/device-tree/product:artwork-device-subtype` | `2436` (`0x984`) | **`1792`** (`0x700`) |
| `/device-tree/product:artwork-scale-factor` | `3` | **`2`** |

### Uygulama Komutu (`~/ios-tulip`)
`mkadt_tulip_mixed.py` yeniden çalıştırıldıktan sonra `tulip-mixed.adt` üzerine uygulanabilir:

```bash
python3 - << 'EOF'
import struct, sys
sys.path.insert(0, "tools")
import adt

root, _ = adt.parse(open("tulip-mixed.adt", "rb").read())

def find(node, path):
    cur = node
    for part in path.split("/"):
        cur = next(c for c in cur.children if c.name == part)
    return cur

def set_u32(node, key, val):
    raw = struct.pack("<I", val)
    for i, (k, fl, v) in enumerate(node.props):
        if k == key:
            node.props[i] = (k, fl, raw)
            return
    node.props.append((key, 0, raw))

disp0 = find(root, "arm-io/disp0")
set_u32(disp0, "canvas-width", 828)
set_u32(disp0, "canvas-height", 1792)

chosen = find(root, "chosen")
set_u32(chosen, "display-scale", 2)
chosen.props = [(k, fl, v) for (k, fl, v) in chosen.props if k != "display-corner-radius"]

product = find(root, "product")
set_u32(product, "artwork-device-subtype", 1792)
set_u32(product, "artwork-scale-factor", 2)

open("tulip-mixed.adt", "wb").write(adt.serialize(root))
EOF
