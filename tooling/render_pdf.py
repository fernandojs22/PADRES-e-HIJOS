"""Exporta una imagen PNG por página de un PDF para revisarlo."""

import argparse
from contextlib import closing
from pathlib import Path

import pypdfium2


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('pdf', type=Path)
    parser.add_argument('output_dir', type=Path)
    args = parser.parse_args()

    with pypdfium2.PdfDocument(args.pdf) as document:
        args.output_dir.mkdir(parents=True, exist_ok=True)
        for index in range(len(document)):
            output = args.output_dir / f'{args.pdf.stem}-{index + 1:02d}.png'
            with closing(document[index]) as page, closing(page.render(scale=1.5)) as bitmap:
                bitmap.to_pil().save(output)
            print(output)


if __name__ == '__main__':
    main()
