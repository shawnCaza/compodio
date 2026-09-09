from PIL import Image
from matplotlib import image
from super_image import EdsrModel, ImageLoader

image_path = "/Users/scaza/Documents/interconnected family media/disconnected/ChatGPT Image Jun 18, 2026, 11_59_43 AM.png"
photo = Image.open(image_path)
model = EdsrModel.from_pretrained("eugenesiow/edsr-base", scale=2)
inputs = ImageLoader.load_image(photo)
preds = model(inputs)
scaled_path = f"/Users/scaza/Documents/interconnected family media/disconnected/disconnected_large.png"
ImageLoader.save_image(preds, scaled_path)
