# Resizes tool/icon_1024.png into the Android launcher mipmaps.
from PIL import Image
src = Image.open('tool/icon_1024.png').convert('RGB')
for folder, size in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    src.resize((size, size), Image.LANCZOS).save(f'android/app/src/main/res/mipmap-{folder}/ic_launcher.png')
print('icons written')
