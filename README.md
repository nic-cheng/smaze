# smaze
Verilog implementation of a maze-solving game with snake movement controls. Meant for a DE1-SoC FPGA.

## Resize images

```bash
python3 -m pip install Pillow
python3 tools/resize_image.py input.png output.png
```

Resizes one image to 160 × 120 using nearest-neighbor sampling, preserving
proportions and transparency. Padding repeats the nearest edge pixels. The image
is centered, with any extra padding pixel on the right or bottom. Fine details
can disappear when downscaling.

Before resizing, dark gaps up to 5 source pixels wide between identical colours
are filled to join the squares within letters. Adjust this with `--close-gaps N`,
or use `--close-gaps 0` for plain nearest-neighbor resizing. Colours are copied
without averaging; larger spaces remain intact.
