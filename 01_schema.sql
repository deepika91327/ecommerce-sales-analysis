-- E-commerce Sales Analysis | Schema (MySQL 8.0+)
CREATE DATABASE IF NOT EXISTS ecommerce_db;
USE ecommerce_db;

DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    customer_id  INT PRIMARY KEY,
    full_name    VARCHAR(100) NOT NULL,
    email        VARCHAR(120) NOT NULL UNIQUE,
    city         VARCHAR(60)  NOT NULL,
    state        VARCHAR(60)  NOT NULL,
    signup_date  DATE         NOT NULL
);

CREATE TABLE products (
    product_id    INT PRIMARY KEY,
    product_name  VARCHAR(120)  NOT NULL,
    category      VARCHAR(50)   NOT NULL,
    unit_price    DECIMAL(10,2) NOT NULL CHECK (unit_price > 0),
    cost_price    DECIMAL(10,2) NOT NULL CHECK (cost_price > 0)
);

CREATE TABLE orders (
    order_id                INT PRIMARY KEY,
    customer_id             INT         NOT NULL,
    order_date              DATE        NOT NULL,
    status                  VARCHAR(20) NOT NULL
        CHECK (status IN ('Shipped','Delivered','Cancelled','Returned')),
    expected_delivery_date  DATE,
    delivered_date          DATE,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
    order_item_id  INT PRIMARY KEY,
    order_id       INT           NOT NULL,
    product_id     INT           NOT NULL,
    quantity       INT           NOT NULL CHECK (quantity > 0),
    unit_price     DECIMAL(10,2) NOT NULL,
    discount_pct   DECIMAL(5,2)  NOT NULL DEFAULT 0,
    FOREIGN KEY (order_id)   REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE payments (
    payment_id      INT PRIMARY KEY,
    order_id        INT           NOT NULL,
    payment_method  VARCHAR(30)   NOT NULL,
    amount          DECIMAL(10,2) NOT NULL,
    payment_date    DATE          NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);
