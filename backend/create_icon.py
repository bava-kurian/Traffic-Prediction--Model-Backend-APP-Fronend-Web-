from PIL import Image, ImageDraw

def create_icon():
    # Create a 1024x1024 image (standard icon size)
    size = (1024, 1024)
    image = Image.new('RGB', size, color='#1E1E1E') # Dark background
    draw = ImageDraw.Draw(image)

    # Draw Traffic Light Housing
    housing_rect = [300, 100, 724, 924]
    draw.rectangle(housing_rect, fill='#333333', outline='#555555', width=10)

    # Draw Lights
    light_radius = 100
    x_center = 512
    
    # Red Light
    draw.ellipse([x_center - light_radius, 200 - light_radius, x_center + light_radius, 200 + light_radius], fill='#FF0000', outline='#880000', width=5)
    
    # Yellow Light
    draw.ellipse([x_center - light_radius, 512 - light_radius, x_center + light_radius, 512 + light_radius], fill='#FFA500', outline='#885500', width=5)
    
    # Green Light
    draw.ellipse([x_center - light_radius, 824 - light_radius, x_center + light_radius, 824 + light_radius], fill='#00FF00', outline='#008800', width=5)

    # Save
    output_path = r'../app/assets/icon.png'
    image.save(output_path)
    print(f"Icon saved to {output_path}")

if __name__ == "__main__":
    create_icon()
