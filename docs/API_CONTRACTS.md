# API Contracts (Salon Management)

Base URL: `http://localhost:9000` (or your deployment URL). All authenticated endpoints require header: `Authorization: Bearer <accessToken>`.

---

## Auth

### POST /auth/register

**Request**
```json
{
  "salonName": "string",
  "phone": "string",
  "email": "string (optional)",
  "password": "string (min 6)"
}
```

**Response** `200/201`
```json
{
  "accessToken": "string",
  "user": {
    "id": "uuid",
    "salonId": "uuid",
    "role": "owner",
    "phone": "string"
  }
}
```

### POST /auth/login

**Request**
```json
{
  "phone": "string",
  "password": "string"
}
```

**Response** `200`
```json
{
  "accessToken": "string",
  "user": {
    "id": "uuid",
    "salonId": "uuid",
    "role": "owner | staff",
    "phone": "string"
  }
}
```

---

## Salons

### GET /salons/me

**Response** `200`
```json
{
  "id": "uuid",
  "name": "string"
}
```

---

## Services

### GET /services

**Response** `200` – array of:
```json
{
  "id": "uuid",
  "salonId": "uuid",
  "name": "string",
  "price": "string (decimal)"
}
```

### POST /services

**Request**
```json
{
  "name": "string",
  "price": "number"
}
```

### PATCH /services/:id

**Request** – partial: `{ "name": "string?", "price": "number?" }`

### DELETE /services/:id

**Response** `200`

---

## Sales

### GET /sales

Query: `from`, `to` (ISO date strings, optional).

**Response** `200` – array of sales (with optional `service` relation).

### POST /sales

**Request** (manual cash/card sale)
```json
{
  "amount": "number",
  "serviceId": "uuid (optional)"
}
```

**Response** `201` – sale object.

### POST /sales/mpesa

**Request**
```json
{
  "amount": "number",
  "phone": "string (Kenyan, e.g. 254712345678)",
  "serviceId": "uuid (optional)"
}
```

**Response** `200/201`
```json
{
  "saleId": "uuid",
  "checkoutRequestId": "string",
  "merchantRequestId": "string",
  "message": "string"
}
```

---

## Expenses

### GET /expenses

Query: `from`, `to` (optional).

### POST /expenses

**Request**
```json
{
  "category": "string",
  "amount": "number",
  "paymentMethod": "string",
  "description": "string (optional)"
}
```

### PATCH /expenses/:id, DELETE /expenses/:id

Standard CRUD.

---

## Purchases

### GET /purchases

Query: `from`, `to` (optional).

### POST /purchases

**Request**
```json
{
  "item": "string",
  "quantity": "number",
  "totalCost": "number"
}
```

### PATCH /purchases/:id, DELETE /purchases/:id

Standard CRUD.

---

## Reports

### GET /reports/home

**Response** `200`
```json
{
  "todayIncome": "number",
  "todayExpenses": "number",
  "todayPurchases": "number",
  "todayProfit": "number",
  "dailyProfit": {
    "income": "number",
    "expenses": "number",
    "purchases": "number",
    "profit": "number",
    "from": "ISO date",
    "to": "ISO date"
  },
  "weeklyProfit": { "..." },
  "monthlyProfit": { "..." }
}
```

### GET /reports/profit/daily

Query: `date` (optional, ISO date).

**Response** `200` – `ProfitSummary` (income, expenses, purchases, profit, from, to).

### GET /reports/profit/weekly, GET /reports/profit/monthly

Query: `date` (optional). Same shape as daily.

---

## M-Pesa (webhook)

### POST /mpesa/callback

**Public** (no auth). Body: Safaricom STK callback JSON. Backend responds with `{ "ResultCode": 0, "ResultDesc": "Success" }` and processes idempotently by `CheckoutRequestID`.

---

## Error responses

- `400` – Validation / bad request (body may contain message).
- `401` – Unauthorized (missing or invalid token).
- `404` – Resource not found.
- `409` – Conflict (e.g. phone already registered).
