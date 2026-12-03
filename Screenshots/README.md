# Screenshots/

Исходники скриншотов для страницы App Store:

```
gr/iphone/01.png, 02.png, ...   — группа gr по ТЗ
gr/ipad/01.png, ...
wh/iphone/01.png, ...           — группа wh по ТЗ
wh/ipad/01.png, ...
```

- Порядок в сторе — по имени файла (`01`, `02`, ...).
- Целевые размеры: iphone 1242×2688, ipad 2048×2732.
  Если размер исходника иной — workflow отресайзит через `sips`.
- Какая локаль каким набором пользуется — карта в `.github/workflows/upload_screenshots.yml`.
- Загрузка: Actions → "📸 Upload App Store Screenshots".
