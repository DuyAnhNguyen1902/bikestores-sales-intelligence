# Source Data Dictionary

## Sales schema

| Table | Business grain | Primary key | Important foreign keys |
|---|---|---|---|
| `sales.customers` | One customer | `customer_id` | None |
| `sales.orders` | One order | `order_id` | `customer_id`, `store_id`, `staff_id` |
| `sales.order_items` | One product line in an order | `order_id`, `item_id` | `order_id`, `product_id` |
| `sales.stores` | One store | `store_id` | None |
| `sales.staffs` | One staff member | `staff_id` | `store_id`, `manager_id` |

## Production schema

| Table | Business grain | Primary key | Important foreign keys |
|---|---|---|---|
| `production.products` | One product | `product_id` | `brand_id`, `category_id` |
| `production.categories` | One product category | `category_id` | None |
| `production.brands` | One brand | `brand_id` | None |
| `production.stocks` | One product at one store | `store_id`, `product_id` | `store_id`, `product_id` |

## Important source fields

| Field | Meaning | Notes |
|---|---|---|
| `sales.orders.order_status` | Operational order status | 1 Pending, 2 Processing, 3 Rejected, 4 Completed |
| `sales.orders.order_date` | Date order was placed | Primary reporting date |
| `sales.orders.required_date` | Requested fulfilment date | Used for on-time shipping |
| `sales.orders.shipped_date` | Actual shipping date | May be null for unshipped orders |
| `sales.order_items.quantity` | Units on an order line | Expected to be positive |
| `sales.order_items.list_price` | Transactional list price | Use this value for historical revenue |
| `sales.order_items.discount` | Discount rate | Expected range: 0 to 1 |
| `production.stocks.quantity` | Current inventory quantity | Not a historical snapshot |

