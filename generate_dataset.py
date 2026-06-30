"""
E-Commerce Dataset Generator
Generates a realistic dataset mimicking Superstore-style data
"""

import pandas as pd
import numpy as np
from datetime import datetime, timedelta
import random
import warnings
warnings.filterwarnings('ignore')

np.random.seed(42)
random.seed(42)

# ── CONFIG ──────────────────────────────────────────────────────────────────
N_ORDERS     = 10_000
START_DATE   = datetime(2021, 1, 1)
END_DATE     = datetime(2024, 12, 31)

REGIONS      = ['East', 'West', 'Central', 'South']
SEGMENTS     = ['Consumer', 'Corporate', 'Home Office']
SHIP_MODES   = ['Standard Class', 'Second Class', 'First Class', 'Same Day']
SHIP_DAYS    = {'Standard Class': (3, 7), 'Second Class': (2, 5),
                'First Class': (1, 3),  'Same Day': (0, 1)}

CATEGORIES = {
    'Technology': {
        'Sub-Category': ['Phones', 'Computers', 'Accessories', 'Copiers'],
        'base_price':   [400, 900, 80, 1200],
        'base_margin':  [0.18, 0.12, 0.25, 0.20],
    },
    'Furniture': {
        'Sub-Category': ['Chairs', 'Tables', 'Bookcases', 'Furnishings'],
        'base_price':   [250, 500, 180, 90],
        'base_margin':  [0.08, -0.05, 0.05, 0.12],   # Tables often loss-making
    },
    'Office Supplies': {
        'Sub-Category': ['Binders', 'Paper', 'Storage', 'Art', 'Labels',
                         'Fasteners', 'Envelopes', 'Appliances', 'Supplies'],
        'base_price':   [30, 15, 60, 20, 10, 5, 8, 150, 45],
        'base_margin':  [0.20, 0.22, 0.15, 0.28, 0.32, 0.35, 0.30, 0.14, 0.10],
    },
}

STATE_REGION = {
    'East':    ['New York','Pennsylvania','Ohio','Virginia','Massachusetts',
                'New Jersey','Connecticut','Maryland','Maine','New Hampshire'],
    'West':    ['California','Washington','Oregon','Colorado','Nevada',
                'Arizona','Utah','Idaho','Montana','Wyoming'],
    'Central': ['Texas','Illinois','Minnesota','Michigan','Missouri',
                'Wisconsin','Indiana','Iowa','Kansas','Nebraska'],
    'South':   ['Florida','Georgia','North Carolina','Tennessee','Alabama',
                'Louisiana','South Carolina','Mississippi','Arkansas','Kentucky'],
}

CITIES = {
    'New York': ['New York City','Buffalo','Rochester'],
    'California': ['Los Angeles','San Francisco','San Diego','Sacramento'],
    'Texas': ['Houston','Dallas','Austin','San Antonio'],
    'Florida': ['Miami','Orlando','Tampa','Jacksonville'],
    'Illinois': ['Chicago','Springfield','Peoria'],
    'Pennsylvania': ['Philadelphia','Pittsburgh','Allentown'],
    'Ohio': ['Columbus','Cleveland','Cincinnati'],
    'Georgia': ['Atlanta','Savannah','Augusta'],
    'Washington': ['Seattle','Spokane','Tacoma'],
    'Virginia': ['Richmond','Norfolk','Arlington'],
}
DEFAULT_CITY = ['Springfield','Riverside','Madison','Georgetown','Arlington']

# ── HELPERS ─────────────────────────────────────────────────────────────────
def random_date(start, end):
    delta = (end - start).days
    return start + timedelta(days=random.randint(0, delta))

def build_product_list():
    rows = []
    pid  = 1
    for cat, info in CATEGORIES.items():
        for i, sub in enumerate(info['Sub-Category']):
            for j in range(4):          # 4 products per sub-category
                rows.append({
                    'Product_ID':       f'PROD-{pid:04d}',
                    'Product_Name':     f'{sub} Model {chr(65+j)}',
                    'Category':         cat,
                    'Sub_Category':     sub,
                    'Base_Price':       info['base_price'][i] * (0.8 + 0.4*random.random()),
                    'Base_Margin':      info['base_margin'][i],
                })
                pid += 1
    return pd.DataFrame(rows)

def build_customers(n=800):
    rows = []
    for i in range(1, n+1):
        region = random.choice(REGIONS)
        state  = random.choice(STATE_REGION[region])
        city   = random.choice(CITIES.get(state, DEFAULT_CITY))
        rows.append({
            'Customer_ID':   f'CUST-{i:04d}',
            'Customer_Name': f'Customer_{i}',
            'Segment':       random.choice(SEGMENTS),
            'Region':        region,
            'State':         state,
            'City':          city,
        })
    return pd.DataFrame(rows)

# ── GENERATE CORE TABLES ─────────────────────────────────────────────────────
products  = build_product_list()
customers = build_customers(800)

orders_list = []
order_id = 1

for _ in range(N_ORDERS):
    cust      = customers.sample(1).iloc[0]
    prod      = products.sample(1).iloc[0]
    order_dt  = random_date(START_DATE, END_DATE)
    ship_mode = random.choice(SHIP_MODES)
    lo, hi    = SHIP_DAYS[ship_mode]
    ship_dt   = order_dt + timedelta(days=random.randint(lo, hi))

    quantity  = random.randint(1, 10)
    unit_price= prod['Base_Price']

    # discount logic: high discounts → losses (business problem!)
    disc_prob = [0.50, 0.25, 0.15, 0.07, 0.03]
    discount  = random.choices([0, 0.10, 0.20, 0.30, 0.40, 0.50],
                                weights=[50,20,15,8,5,2])[0]

    sales     = round(unit_price * quantity * (1 - discount), 2)
    margin    = prod['Base_Margin'] - discount * 1.8   # discounts crush margins
    profit    = round(sales * margin, 2)
    shipping_cost = round(random.uniform(3, 25) * quantity * 0.3, 2)

    # introduce returns (~8%)
    returned  = 1 if random.random() < 0.08 else 0

    orders_list.append({
        'Order_ID':       f'ORD-{order_id:06d}',
        'Order_Date':     order_dt.strftime('%Y-%m-%d'),
        'Ship_Date':      ship_dt.strftime('%Y-%m-%d'),
        'Ship_Mode':      ship_mode,
        'Customer_ID':    cust['Customer_ID'],
        'Customer_Name':  cust['Customer_Name'],
        'Segment':        cust['Segment'],
        'Region':         cust['Region'],
        'State':          cust['State'],
        'City':           cust['City'],
        'Product_ID':     prod['Product_ID'],
        'Product_Name':   prod['Product_Name'],
        'Category':       prod['Category'],
        'Sub_Category':   prod['Sub_Category'],
        'Sales':          sales,
        'Quantity':       quantity,
        'Discount':       discount,
        'Profit':         profit,
        'Shipping_Cost':  shipping_cost,
        'Returned':       returned,
        'Ship_Delay_Days': (ship_dt - order_dt).days,
    })
    order_id += 1

df = pd.DataFrame(orders_list)

# ── SAVE ─────────────────────────────────────────────────────────────────────
df.to_csv('/home/claude/ecommerce_analytics/data/ecommerce_orders.csv', index=False)
products.to_csv('/home/claude/ecommerce_analytics/data/products.csv', index=False)
customers.to_csv('/home/claude/ecommerce_analytics/data/customers.csv', index=False)

print(f"✅ Orders:    {len(df):,}")
print(f"✅ Products:  {len(products):,}")
print(f"✅ Customers: {len(customers):,}")
print(f"\nSample profit range: ${df['Profit'].min():,.2f} – ${df['Profit'].max():,.2f}")
print(f"Loss-making rows:    {(df['Profit'] < 0).sum():,} ({(df['Profit']<0).mean()*100:.1f}%)")
print(f"Returned orders:     {df['Returned'].sum():,}")
