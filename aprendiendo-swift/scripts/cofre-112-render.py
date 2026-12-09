import pypdfium2 as pdfium
from PIL import Image
pdf = pdfium.PdfDocument('aprendiendo-swift/112-historial-familiar-y-correcciones.pdf')
combined = Image.new('RGB', (600 * len(pdf), 849), 'white')
for number, page in enumerate(pdf):
    bitmap = page.render(scale=1.0)
    image = bitmap.to_pil()
    image.save(f'/tmp/cofre-112-review-{number+1}.png')
    combined.paste(image, (600 * number, 0))
    print(number + 1, len(page.get_textpage().get_text_range()), len(list(page.get_objects())))
combined.thumbnail((1600, 849))
combined.save('/tmp/cofre-112-review.png')
