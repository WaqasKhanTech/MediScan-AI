"""Create the synthetic part of the MediScan pilot extension. Requires Pillow."""
import csv
import os
from io import BytesIO, StringIO
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
# Previously scanned demo IDs stay in validation. Each ID has three related views.
SPLITS = {
    "validation": ([3, 5, 7, 9], [11, 19], ["CITY LIBRARY", "TRAIN TICKET"]),
    "test": ([1, 2, 4, 6, 8, 10], [20, 50, 90],
             ["PAPER FOLDER", "GARDEN TOOLS", "OFFICE SUPPLIES"]),
}
PAIRS = [("blurry", "angled"), ("low_light", "partial")]
FIELDS = ["image_id", "image_path", "ground_truth_text", "expected_medicine_id",
          "catalog_present", "image_condition", "source_group", "category",
          "reference_scope"]


def font_path():
    # Use one font throughout the experiment, regardless of class or split.
    paths = [Path(os.environ.get("WINDIR", "C:/Windows")) / "Fonts/arialbd.ttf",
             Path("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"),
             Path("/System/Library/Fonts/Supplemental/Arial Bold.ttf")]
    for path in paths:
        if path.is_file():
            return path
    raise SystemExit("No supported font found. Use the supplied PNG files instead.")


def draw_label(lines, face):
    # RGB stores the red, green and blue intensity of each pixel.
    im = Image.new("RGB", (1200, 480), "#e3e8ed")
    pen = ImageDraw.Draw(im)
    pen.rounded_rectangle((36, 36, 1164, 444), 24, fill="white", outline="#b6c5cf", width=3)
    pen.rounded_rectangle((68, 80, 81, 400), 6, fill="#087d78")
    for i, line in enumerate(lines):
        size = 86 if i == 0 else 59
        while True:
            font = ImageFont.truetype(str(face), size)
            if pen.textlength(line, font=font) <= 990:
                break
            size -= 2
        pen.text((130, 182 + i * 120), line, font=font, anchor="lm",
                 fill="#152f48" if i == 0 else "#36536a")
    return im


def transform(im, condition, number):
    if condition == "blurry":
        return im.filter(ImageFilter.GaussianBlur(radius=4))
    if condition == "angled":
        # In-plane rotation, keeping both lines inside the frame.
        return im.rotate(13 if number % 3 else -13, expand=True,
                         resample=Image.Resampling.BICUBIC, fillcolor="#e3e8ed")
    if condition == "low_light":
        return ImageEnhance.Brightness(im).enhance(0.32)
    if condition == "partial":
        # Cover part of the first word, leaving the numeric identifier visible.
        im = im.copy()
        ImageDraw.Draw(im).rectangle((184, 115, 255, 235), fill="#c3cad0")
    return im


def build():
    face = font_path()
    print("Font:", face.name)
    files = {}
    for split, (known, absent, controls) in SPLITS.items():
        rows = []

        def add(group, category, text, number, conditions):
            present = category == "known"
            folder = "known" if present else "unknown"
            base = draw_label(text, face)
            for condition in conditions:
                key = f"{split}_{group}_{condition}"
                rel = f"images/{split}/{folder}/{key}.png"
                data = BytesIO()
                transform(base, condition, number).save(data, format="PNG")
                files[ROOT / rel] = data.getvalue()
                rows.append([key, rel, "\n".join(text), group if present else "",
                             str(present).lower(), condition, group, category,
                             "full_label_recovery" if condition == "partial" else "visible_text"])

        for i, number in enumerate(known + absent):
            label = [f"DEMO MEDICINE {number:02}", f"DEMO GENERIC {number:02}"]
            if number in known:
                add(f"demo-{number:02}", "known", label, number, ("clear", *PAIRS[i % 2]))
            else:
                add(f"absent-{number:02}", "numeric_conflict", label, number, ("clear",))
        for title in controls:
            add(title.lower().replace(" ", "-"), "non_medicine",
                [title, "GENERAL INFORMATION"], 0, ("clear",))
        output = StringIO(newline="")
        writer = csv.writer(output)
        writer.writerow(FIELDS)
        writer.writerows(rows)
        files[ROOT / "datasets" / split / "synthetic_ground_truth.csv"] = output.getvalue().encode("utf-8-sig")
        print(f"{split}: {len(rows)} synthetic cases")
    return files


def main():
    files = build()
    conflicts = [p for p, data in files.items() if p.exists() and p.read_bytes() != data]
    if conflicts:
        raise SystemExit(f"Existing files differ. Nothing written. First conflict: {conflicts[0]}")
    created = 0
    for path, data in files.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        if not path.exists():
            with path.open("xb") as stream:
                stream.write(data)
            created += 1
    print(f"Created {created} files. Verified {len(files)} outputs.")


if __name__ == "__main__":
    main()
