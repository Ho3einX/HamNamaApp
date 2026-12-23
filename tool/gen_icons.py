"""Renders launcher icons from the vector brand mark (requires: pip install cairosvg)."""
import json, os
import cairosvg

ROOT = os.path.join(os.path.dirname(__file__), '..')
res = f'{ROOT}/android/app/src/main/res'
dens = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
for d, k in dens.items():
    os.makedirs(f'{res}/mipmap-{d}', exist_ok=True)
    cairosvg.svg2png(url=f'{ROOT}/assets/brand/app_icon.svg', write_to=f'{res}/mipmap-{d}/ic_launcher.png', output_width=int(48 * k), output_height=int(48 * k))
    cairosvg.svg2png(url=f'{ROOT}/assets/brand/adaptive_foreground.svg', write_to=f'{res}/mipmap-{d}/ic_launcher_foreground.png', output_width=int(108 * k), output_height=int(108 * k))
    cairosvg.svg2png(url=f'{ROOT}/assets/brand/adaptive_foreground.svg', write_to=f'{res}/mipmap-{d}/ic_launcher_monochrome.png', output_width=int(108 * k), output_height=int(108 * k))
os.makedirs(f'{res}/mipmap-anydpi-v26', exist_ok=True)
with open(f'{res}/mipmap-anydpi-v26/ic_launcher.xml', 'w') as f:
    f.write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
''')
os.makedirs(f'{res}/values', exist_ok=True)
with open(f'{res}/values/ic_launcher_background.xml', 'w') as f:
    f.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="ic_launcher_background">#09080A</color>\n</resources>\n')
# splash mark
os.makedirs(f'{res}/drawable-nodpi', exist_ok=True)
cairosvg.svg2png(url=f'{ROOT}/assets/brand/mark.svg', write_to=f'{res}/drawable-nodpi/splash_mark.png', output_width=288, output_height=288)

ios = f'{ROOT}/ios/Runner/Assets.xcassets/AppIcon.appiconset'
for fn in os.listdir(ios):
    if fn.endswith('.png'): os.remove(f'{ios}/{fn}')
cairosvg.svg2png(url=f'{ROOT}/assets/brand/app_icon_square.svg', write_to=f'{ios}/AppIcon-1024.png', output_width=1024, output_height=1024, background_color='#09080A')
json.dump({'images': [{'filename': 'AppIcon-1024.png', 'idiom': 'universal', 'platform': 'ios', 'size': '1024x1024'}], 'info': {'author': 'xcode', 'version': 1}}, open(f'{ios}/Contents.json', 'w'), indent=2)
ls = f'{ROOT}/ios/Runner/Assets.xcassets/LaunchImage.imageset'
if os.path.isdir(ls):
    for fn, k in (('LaunchImage.png', 1), ('LaunchImage@2x.png', 2), ('LaunchImage@3x.png', 3)):
        cairosvg.svg2png(url=f'{ROOT}/assets/brand/mark.svg', write_to=f'{ls}/{fn}', output_width=96 * k, output_height=96 * k)
print('icons rendered')
