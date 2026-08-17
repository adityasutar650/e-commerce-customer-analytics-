import csv
import random
from datetime import datetime, timedelta
from pathlib import Path

random.seed(42)
OUT = Path(__file__).resolve().parents[1] / "data"
OUT.mkdir(exist_ok=True)

N_CUSTOMERS = 10000
N_PRODUCTS = 500
N_ORDERS = 50000

cities = [
    ("Mumbai","Maharashtra"),("Pune","Maharashtra"),("Nagpur","Maharashtra"),
    ("Bengaluru","Karnataka"),("Delhi","Delhi"),("Hyderabad","Telangana"),
    ("Chennai","Tamil Nadu"),("Ahmedabad","Gujarat"),("Jaipur","Rajasthan"),
    ("Kolkata","West Bengal")
]
channels = ["Organic","Google Ads","Instagram","Referral","Email","Affiliate"]
categories = {
    "Electronics":["Mobiles","Laptops","Audio"],
    "Fashion":["Men","Women","Footwear"],
    "Home":["Furniture","Kitchen","Decor"],
    "Beauty":["Skincare","Makeup","Haircare"],
    "Sports":["Fitness","Outdoor","Accessories"]
}
payment_methods = ["UPI","Credit Card","Debit Card","Net Banking","Wallet"]
statuses = ["Delivered","Delivered","Delivered","Delivered","Cancelled","Returned"]

def write_csv(name, fields, rows):
    with open(OUT/name, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(fields)
        w.writerows(rows)

start = datetime(2025,1,1)

# Customers
customers = []
for i in range(1, N_CUSTOMERS+1):
    city,state = random.choice(cities)
    signup = start.date() + timedelta(days=random.randint(0, 500))
    customers.append([i, signup, city, state, random.randint(18,65),
                      random.choice(["Male","Female","Other"]),
                      random.choice(channels)])
write_csv("customers.csv",
          ["customer_id","signup_date","city","state","age","gender","acquisition_channel"],
          customers)

# Products
products=[]
pid=1
for category, subs in categories.items():
    for sub in subs:
        for _ in range((N_PRODUCTS + 14)//15):
            price = round(random.uniform(300,50000),2)
            cost = round(price*random.uniform(.45,.78),2)
            products.append([pid,f"{sub} Product {pid}",category,sub,price,cost])
            pid += 1
products=products[:N_PRODUCTS]
write_csv("products.csv",
          ["product_id","product_name","category","subcategory","price","cost"],
          products)

product_map={p[0]:p for p in products}
customer_map={c[0]:c for c in customers}

orders=[]
items=[]
payments=[]
reviews=[]
returns=[]
item_id=1
payment_id=1
review_id=1
return_id=1

for oid in range(1,N_ORDERS+1):
    customer_id=random.randint(1,N_CUSTOMERS)
    dt=start + timedelta(days=random.randint(0,500), hours=random.randint(0,23), minutes=random.randint(0,59))
    status=random.choice(statuses)
    c=customer_map[customer_id]
    order_city,order_state=c[2],c[3]
    orders.append([oid,customer_id,dt.strftime("%Y-%m-%d %H:%M:%S"),status,order_city,order_state])

    basket=random.randint(1,4)
    chosen=random.sample(range(1,N_PRODUCTS+1),basket)
    total=0
    for product_id in chosen:
        p=product_map[product_id]
        qty=random.randint(1,3)
        discount=random.choice([0,0,0,5,10,15,20])
        unit_price=p[4]
        items.append([item_id,oid,product_id,qty,unit_price,discount])
        total += qty*unit_price*(1-discount/100)
        if status=="Returned" and random.random()<.7:
            returns.append([return_id,oid,product_id,(dt+timedelta(days=random.randint(5,30))).date(),
                            random.choice(["Damaged","Wrong Size","Changed Mind","Not as Expected"]),qty])
            return_id += 1
        if random.random()<.25:
            reviews.append([review_id,customer_id,product_id,oid,random.randint(1,5),
                            (dt+timedelta(days=random.randint(1,45))).date()])
            review_id += 1
        item_id += 1

    payments.append([payment_id,oid,random.choice(payment_methods),
                     random.choice(["Success","Success","Success","Failed"]),round(total,2)])
    payment_id += 1

write_csv("orders.csv",["order_id","customer_id","order_date","status","shipping_city","shipping_state"],orders)
write_csv("order_items.csv",["order_item_id","order_id","product_id","quantity","unit_price","discount_pct"],items)
write_csv("payments.csv",["payment_id","order_id","payment_method","payment_status","amount"],payments)
write_csv("reviews.csv",["review_id","customer_id","product_id","order_id","rating","review_date"],reviews)
write_csv("returns.csv",["return_id","order_id","product_id","return_date","return_reason","quantity"],returns)

print("Generated:")
for f in OUT.glob("*.csv"):
    print(f.name, f.stat().st_size, "bytes")
