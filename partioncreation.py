import os
import csv
import json
import hashlib

prodfile = 'product_master_data.csv'
part_dir = 'product_partitions'
index_file = 'product_index.json'
num_partitions = 100 

print(f"Creating partition directory: {part_dir}")
os.makedirs(part_dir, exist_ok=True)


file_writers = {}
csv_writers = {}
headers = []

try:
   
    with open(prodfile, mode='r', encoding='utf-8-sig') as f:
        reader = csv.reader(f)
        headers = [name.strip() for name in next(reader)]

    
    for i in range(num_partitions):
        part_filename = os.path.join(part_dir, f'part-{i:03d}.csv')
        f = open(part_filename, mode='w', encoding='utf-8-sig', newline='')
        file_writers[i] = f
        csv_writers[i] = csv.writer(f)
        csv_writers[i].writerow(headers) 

    product_index = {} 
    
    with open(prodfile, mode='r', encoding='utf-8-sig') as f:
        reader = csv.DictReader(f)
        reader.fieldnames = [name.strip() for name in reader.fieldnames]
        
        for row in reader:
            pid = row['Product_ID']
            
            
            hash_val = int(hashlib.md5(pid.encode()).hexdigest(), 16)
            part_idx = hash_val % num_partitions
            
            
            csv_writers[part_idx].writerow(row.values())
            
           
            product_index[pid] = os.path.join(part_dir, f'part-{part_idx:03d}.csv')

    print(f"Finished partitioning {prodfile}")

   
    with open(index_file, 'w', encoding='utf-8') as f:
        json.dump(product_index, f)
    print(f"Saved index to {index_file}")

finally:
    
    for f in file_writers.values():
        f.close()