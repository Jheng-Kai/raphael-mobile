import json
import re
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageColor, ImageOps

phone = Path(__file__).resolve().parents[1]
desktop = Path(sys.argv[1]) / "app"
mark = Image.open(desktop / "public/brand/app-icon.png").convert("RGBA")
styles = (desktop / "src/main/styles.css").read_text(encoding="utf-8")
light, dark = re.findall(r"--content:\s*(#[\da-fA-F]{6});", styles)
info = {"version": 1, "author": "xcode"}


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8", newline="\n")


def catalog(folder, **data):
    write(folder / "Contents.json", json.dumps({**data, "info": info}, indent=2) + "\n")


def icon(path, size, width, background=None, mode=None):
    face = mark.resize((width, width), Image.Resampling.LANCZOS)
    if mode == "monochrome":
        ink = ImageOps.autocontrast(ImageChops.difference(face.getchannel("B"), face.getchannel("R")))
        alpha = ImageChops.multiply(face.getchannel("A"), ink)
        face = Image.new("RGB", face.size, "white")
        face.putalpha(alpha)
    image = Image.new("RGB" if background else "RGBA", (size, size), background)
    offset = (size - width) // 2
    if background:
        image.paste(face, (offset, offset), face)
    else:
        image.alpha_composite(face, (offset, offset))
    if mode == "tinted":
        image = image.convert("L").convert("RGB")
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path)
    with Image.open(path) as saved:
        assert saved.size == (size, size)
        assert saved.mode == ("RGB" if background else "RGBA")
        assert saved.getbbox()


def ios(runner):
    assets = runner / "Assets.xcassets"
    app = assets / "AppIcon.appiconset"
    images = []
    colors = []
    for mode, background in [("light", light), ("dark", dark), ("tinted", dark)]:
        appearance = {} if mode == "light" else {"appearances": [{"appearance": "luminosity", "value": mode}]}
        name = "Icon-App-1024x1024@1x.png" if mode == "light" else f"Icon-{mode}.png"
        icon(app / name, 1024, 816, background, mode)
        images.append({"filename": name, "idiom": "universal", "platform": "ios", "size": "1024x1024", **appearance})
        if mode != "tinted":
            components = {channel: f"{value / 255:.6f}" for channel, value in zip(("red", "green", "blue"), ImageColor.getrgb(background))}
            color = {"color-space": "srgb", "components": {**components, "alpha": "1.000"}}
            colors.append({"idiom": "universal", "color": color, **appearance})
    catalog(app, images=images)
    catalog(assets / "LaunchBackground.colorset", colors=colors)
    launch = assets / "LaunchImage.imageset"
    images = []
    for scale in (1, 2, 3):
        name = "LaunchImage.png" if scale == 1 else f"LaunchImage@{scale}x.png"
        icon(launch / name, 96 * scale, 96 * scale)
        images.append({"filename": name, "idiom": "universal", "scale": f"{scale}x"})
    catalog(launch, images=images)


def android(res):
    for density, scale in [("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4)]:
        size = int(48 * scale)
        icon(res / f"mipmap-{density}/ic_launcher.png", size, size)
        icon(res / f"drawable-{density}/launch_mark.png", size * 2, size * 2)
    icon(res / "drawable-xxxhdpi/ic_face.png", 432, 264)
    icon(res / "drawable-xxxhdpi/ic_mono.png", 432, 264, mode="monochrome")
    ns = 'xmlns:android="http://schemas.android.com/apk/res/android"'
    write(res / "mipmap-anydpi-v26/ic_launcher.xml", f"""<adaptive-icon {ns}>
    <background android:drawable="@color/launch_background"/>
    <foreground android:drawable="@drawable/ic_face"/>
    <monochrome android:drawable="@drawable/ic_mono"/>
</adaptive-icon>
""")
    for suffix, background in [("", light), ("-night", dark)]:
        write(res / f"values{suffix}/launch_colors.xml", f'<resources><color name="launch_background">{background}</color></resources>\n')
        parent = "Black" if suffix else "Light"
        write(res / f"values{suffix}-v31/launch.xml", f"""<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.{parent}.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
        <item name="android:windowSplashScreenBackground">@color/launch_background</item>
        <item name="android:windowSplashScreenAnimatedIcon">@drawable/ic_face</item>
    </style>
</resources>
""")
    write(res / "drawable/launch_background.xml", f"""<layer-list {ns}>
    <item android:drawable="@color/launch_background"/>
    <item><bitmap android:gravity="center" android:src="@drawable/launch_mark"/></item>
</layer-list>
""")


if __name__ == "__main__":
    ios(phone / "ios/Runner")
    android(phone / "android/app/src/main/res")
