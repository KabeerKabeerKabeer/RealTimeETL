import threading
import time
import csv
import collections
import mysql.connector
from datetime import datetime
import queue
import json


hslots = 10000
streambuffsize = 1000
batchsize = 100
transfile = 'transactional_data.csv'
custfile = 'customer_master_data.csv'
index_file = 'product_index.json'
dbpass = ""

class Engine:
    def __init__(self):
        self.streamq = queue.Queue(maxsize=streambuffsize)
        self.hashtable = collections.defaultdict(list)
        self.joinq = collections.deque()
        self.w = hslots
        self.streaming = True
        self.lock = threading.Lock()

def producer(engine):
    print("Stream: Reading transactions")
    count = 0
    with open(transfile, mode='r', encoding='utf-8-sig') as f:
        reader = csv.DictReader(f)
        reader.fieldnames = [name.strip() for name in reader.fieldnames]
        for row in reader:
            engine.streamq.put(row)
            count += 1
    engine.streaming = False
    print(f"Stream: Done. Rows: {count}")

def worker(engine, dbconfig):
    print("Joiner: Started")
    pcount = 0
    scount = 0
    
  
    with open(index_file, 'r', encoding='utf-8') as f:
        product_index = json.load(f)
    print(f"Joiner: Loaded product index")

   
    custs = {}
    with open(custfile, mode='r', encoding='utf-8-sig') as f:
        reader = csv.DictReader(f)
        reader.fieldnames = [name.strip() for name in reader.fieldnames]
        for row in reader:
            custs[row['Customer_ID']] = row
    print(f"Joiner: Loaded {len(custs)} customers")
    
    conn = mysql.connector.connect(**dbconfig)
    curs = conn.cursor()
    
    fact_batch = []
    sql_fact = "insert into fact_sales (customer_id, product_id, store_id, supplier_id, date_id, order_id, quantity, price_per_unit, total_amount) values (%s, %s, %s, %s, %s, %s, %s, %s, %s)"

    
    while engine.streaming or not engine.streamq.empty() or engine.hashtable:
        
        
        with engine.lock:
            while engine.w > 0 and not engine.streamq.empty():
                try:
                    tup = engine.streamq.get_nowait()
                    key = tup.get('Product_ID')
                    if key:
                        engine.hashtable[key].append(tup)
                        if key not in engine.joinq:
                             engine.joinq.append(key)
                        engine.w -= 1
                except queue.Empty:
                    break
        
        if not engine.joinq:
            if not engine.streaming and engine.streamq.empty():
                break
            time.sleep(0.01)
            continue

        
        with engine.lock:
            if not engine.joinq: continue
            key = engine.joinq.popleft()
        
        
        diskbuffer = []
        if key in product_index:
            part_filename = product_index[key]
            try:
                with open(part_filename, mode='r', encoding='utf-8-sig') as f:
                    reader = csv.DictReader(f)
                    for row in reader:
                        if row['Product_ID'] == key:
                            diskbuffer.append(row)
                            # This partition only has this key, but we
                            # respect the vpsize just in case
                            # (vpsize from PDF is 500)
                            if len(diskbuffer) >= 500: 
                                break
            except FileNotFoundError:
                scount += 1
                pass
        
        # 4. Probe Phase
        match = False
        for mrec in diskbuffer:
            pid = mrec['Product_ID']
            
            with engine.lock:
                if pid in engine.hashtable:
                    tuples = engine.hashtable.pop(pid)
                    engine.w += len(tuples)
                    match = True
                else:
                    tuples = []
            
            
            for trow in tuples:
                try:
                    cid = trow['Customer_ID']
                    crec = custs[cid] 

                    dtobj = datetime.strptime(trow['date'], '%Y-%m-%d')
                    dsql = dtobj.strftime('%Y-%m-%d')
                    mon = dtobj.month
                    season = 'Winter' if mon in [12,1,2] else 'Spring' if mon in [3,4,5] else 'Summer' if mon in [6,7,8] else 'Fall'
                    wknd = 1 if dtobj.weekday() >= 5 else 0
                    curs.execute("insert ignore into dim_date values (%s, %s, %s, %s, %s, %s, %s, %s)", (dsql, dtobj.strftime('%A'), dtobj.strftime('%B'), mon, (mon-1)//3 + 1, dtobj.year, wknd, season))

                    curs.execute("insert ignore into dim_product values (%s, %s, %s)", (mrec['Product_ID'], mrec['Product_Category'], f"Product {mrec['Product_ID']}"))
                    curs.execute("insert ignore into dim_customer values (%s, %s, %s, %s, %s, %s, %s)", (crec['Customer_ID'], crec['Gender'], crec['Age'], crec['Occupation'], crec['City_Category'], crec['Stay_In_Current_City_Years'], crec['Marital_Status']))
                    curs.execute("insert ignore into dim_store values (%s, %s)", (mrec['storeID'], mrec['storeName']))
                    curs.execute("insert ignore into dim_supplier values (%s, %s)", (mrec['supplierID'], mrec['supplierName']))
                    
                    qty = int(trow['quantity'])
                    price = float(mrec['price$'])
                    fact_batch.append( (cid, pid, mrec['storeID'], mrec['supplierID'], dsql, trow['orderID'], qty, price, qty * price) )
                    pcount += 1
                except Exception:
                    scount += 1
                    pass
        
        if not match:
            with engine.lock:
                if key in engine.hashtable:
                    tuples = engine.hashtable.pop(key)
                    engine.w += len(tuples)
        
        if len(fact_batch) >= batchsize:
            curs.executemany(sql_fact, fact_batch)
            conn.commit()
            fact_batch = []
            print(f"Processed: {pcount} rows. Skipped: {scount} rows")

    if len(fact_batch) > 0:
        curs.executemany(sql_fact, fact_batch)
        conn.commit()

    curs.close()
    conn.close()
    print(f"ETL Process Done. Total Loaded: {pcount}. Total Skipped: {scount}")

if __name__ == "__main__":
    dbpass = input("Enter DB Password: ")
    dbconfig = {'host':'localhost', 'user':'root', 'password':dbpass, 'database':'walmart_dw'}
    engine = Engine()

    t1 = threading.Thread(target=producer, args=(engine,))
    t2 = threading.Thread(target=worker, args=(engine, dbconfig))

    t1.start()
    t2.start()
    t1.join()
    t2.join()
    print("ETL Process Complete")