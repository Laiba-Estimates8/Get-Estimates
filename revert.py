import os
import re
import glob

def process_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()

    # Remove the import
    content = re.sub(r""import 'package:cached_network_image/cached_network_image\.dart';\n"", '', content)

    # Replace CachedNetworkImage
    # CachedNetworkImage(imageUrl: imageAsset, ... errorWidget: (context, url, error) { ... })
    # becomes Image.network(imageAsset, ... errorBuilder: (context, error, stackTrace) { ... })
    content = re.sub(r'CachedNetworkImage\(\s*imageUrl:\s*([^,]+),', r'Image.network(\n\1,', content)
    content = re.sub(r'errorWidget:\s*\(context,\s*url,\s*error\)', r'errorBuilder: (context, error, stackTrace)', content)

    # Handle the placeholder if any
    content = re.sub(r'placeholder:\s*\([^)]+\)\s*=>\s*const\s*ColoredBox\([^)]+\),?', '', content)

    with open(filepath, 'w', encoding='utf-8') as f:
        f.write(content)

for root, _, files in os.walk('.'):
    for file in files:
        if file.endswith('.dart'):
            process_file(os.path.join(root, file))

