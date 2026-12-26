"""Generate iOS AppIcon + logo imageset for 苦瓜YN from the Android source image."""
import os
from PIL import Image

SRC = r"C:\Users\Lenovo\.dsh\attachments\v1\objects\40\40b38ea69450f32ca001fb83b4c6f56e4fa0ad1e1a9779205d1cff843ecd91c4"
ROOT = r"C:\Users\Lenovo\Documents\deepseek-harness\default-workspace\kugua-yn-ios\KuguaYN"

icon_set = os.path.join(ROOT, "Assets.xcassets", "AppIcon.appiconset")
logo_set = os.path.join(ROOT, "Assets.xcassets", "Logo.imageset")
os.makedirs(icon_set, exist_ok=True)
os.makedirs(logo_set, exist_ok=True)

img = Image.open(SRC).convert("RGBA")
w, h = img.size
print("src", w, h)

# Crop minimal content bbox (non white) then pad to square for icon.
rgb = img.convert("RGB")
bbox = rgb.point(lambda p: 0 if p > 245 else 255).getbbox()
print("bbox", bbox)
if bbox:
    img = img.crop(bbox)

def compose(size, fill, alpha_bg=True):
    """Fit image into square canvas with transparent padding (logo) or opaque fill (icon)."""
    cw, ch = img.size
    canvas = Image.new("RGBA", (size, size), fill)
    target = int(size * 0.82)
    ratio = min(target / cw, target / ch)
    nw, nh = max(1, int(cw * ratio)), max(1, int(ch * ratio))
    r = img.resize((nw, nh), Image.LANCZOS)
    canvas.alpha_composite(r, ((size - nw) // 2, (size - nh) // 2))
    return canvas

# App icon (opaque white background, 1024)
icon = compose(1024, (255, 255, 255, 255))
icon.convert("RGB").save(os.path.join(icon_set, "AppIcon-1024.png"))
print("saved AppIcon-1024")

# Logo (white background, 96/192/288 @1x/2x/3x)
for scale, suffix in ((1, "1x"), (2, "2x"), (3, "3x")):
    s = 96 * scale
    l = compose(s, (255, 255, 255, 255))
    name = "logo@%s.png" % suffix if scale > 1 else "logo@1x.png"
    l.save(os.path.join(logo_set, name))
    print("saved", name, s)

# Contents.json
with open(os.path.join(ROOT, "Assets.xcassets", "Contents.json"), "w", encoding="utf-8") as f:
    f.write('{\n  "info" : {\n    "author" : "xcode",\n    "version" : 1\n  }\n}\n')

with open(os.path.join(icon_set, "Contents.json"), "w", encoding="utf-8") as f:
    f.write('''{
  "images" : [
    {
      "filename" : "AppIcon-1024.png",
      "idiom" : "universal",
      "platform" : "ios",
      "size" : "1024x1024"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
''')

with open(os.path.join(logo_set, "Contents.json"), "w", encoding="utf-8") as f:
    f.write('''{
  "images" : [
    {
      "filename" : "logo@1x.png",
      "idiom" : "universal",
      "scale" : "1x"
    },
    {
      "filename" : "logo@2x.png",
      "idiom" : "universal",
      "scale" : "2x"
    },
    {
      "filename" : "logo@3x.png",
      "idiom" : "universal",
      "scale" : "3x"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
''')
print("done")
