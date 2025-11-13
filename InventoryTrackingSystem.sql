-- =====================================================================
-- INVENTORY TRACKING SYSTEM - COMPLETE DATABASE DESIGN
-- =====================================================================
-- Database: InventoryTrackingDB
-- Purpose: Comprehensive inventory management system
-- =====================================================================

-- Create Database
-- =====================================================================
CREATE DATABASE IF NOT EXISTS InventoryTrackingDB;
USE InventoryTrackingDB;

-- =====================================================================
-- TABLE 1: SUPPLIERS
-- Purpose: Store supplier/vendor information
-- =====================================================================
CREATE TABLE Suppliers (
    SupplierID INT PRIMARY KEY AUTO_INCREMENT,
    SupplierName VARCHAR(100) NOT NULL UNIQUE,
    ContactPerson VARCHAR(100) NOT NULL,
    Email VARCHAR(100) NOT NULL UNIQUE,
    Phone VARCHAR(20) NOT NULL,
    Address VARCHAR(255) NOT NULL,
    City VARCHAR(50) NOT NULL,
    State VARCHAR(50),
    ZipCode VARCHAR(10),
    Country VARCHAR(50) NOT NULL,
    PaymentTerms VARCHAR(50),
    IsActive BOOLEAN DEFAULT TRUE,
    CreatedDate TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_email CHECK (Email LIKE '%@%.%'),
    CONSTRAINT chk_phone CHECK (Phone REGEXP '^[0-9]{10,}$')
);

-- =====================================================================
-- TABLE 2: PRODUCT CATEGORIES
-- Purpose: Categorize products
-- =====================================================================
CREATE TABLE ProductCategories (
    CategoryID INT PRIMARY KEY AUTO_INCREMENT,
    CategoryName VARCHAR(100) NOT NULL UNIQUE,
    Description TEXT,
    CreatedDate TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================================
-- TABLE 3: PRODUCTS
-- Purpose: Store product information
-- Relationships: One-to-Many with ProductCategories
-- =====================================================================
CREATE TABLE Products (
    ProductID INT PRIMARY KEY AUTO_INCREMENT,
    ProductName VARCHAR(150) NOT NULL,
    SKU VARCHAR(50) NOT NULL UNIQUE,
    Description TEXT,
    CategoryID INT NOT NULL,
    SupplierID INT NOT NULL,
    UnitPrice DECIMAL(10, 2) NOT NULL,
    ReorderLevel INT NOT NULL,
    ReorderQuantity INT NOT NULL,
    ManufactureDate DATE,
    ExpiryDate DATE,
    IsActive BOOLEAN DEFAULT TRUE,
    CreatedDate TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_products_category FOREIGN KEY (CategoryID) 
        REFERENCES ProductCategories(CategoryID) ON DELETE RESTRICT,
    CONSTRAINT fk_products_supplier FOREIGN KEY (SupplierID) 
        REFERENCES Suppliers(SupplierID) ON DELETE RESTRICT,
    CONSTRAINT chk_price CHECK (UnitPrice > 0),
    CONSTRAINT chk_reorder_level CHECK (ReorderLevel > 0)
);

-- =====================================================================
-- TABLE 4: WAREHOUSES
-- Purpose: Store warehouse/storage location information
-- =====================================================================
CREATE TABLE Warehouses (
    WarehouseID INT PRIMARY KEY AUTO_INCREMENT,
    WarehouseName VARCHAR(100) NOT NULL UNIQUE,
    Location VARCHAR(255) NOT NULL,
    City VARCHAR(50) NOT NULL,
    State VARCHAR(50),
    ZipCode VARCHAR(10),
    Capacity INT NOT NULL,
    CurrentUtilization INT DEFAULT 0,
    ManagerName VARCHAR(100),
    PhoneNumber VARCHAR(20),
    IsActive BOOLEAN DEFAULT TRUE,
    CreatedDate TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_capacity CHECK (Capacity > 0),
    CONSTRAINT chk_utilization CHECK (CurrentUtilization >= 0 AND CurrentUtilization <= Capacity)
);

-- =====================================================================
-- TABLE 5: INVENTORY (Many-to-Many: Products & Warehouses)
-- Purpose: Track stock levels of products in each warehouse
-- Relationships: Many-to-Many between Products and Warehouses
-- =====================================================================
CREATE TABLE Inventory (
    InventoryID INT PRIMARY KEY AUTO_INCREMENT,
    ProductID INT NOT NULL,
    WarehouseID INT NOT NULL,
    QuantityOnHand INT NOT NULL DEFAULT 0,
    QuantityReserved INT DEFAULT 0,
    AvailableQuantity INT GENERATED ALWAYS AS (QuantityOnHand - QuantityReserved) STORED,
    LastCountDate DATE,
    LastUpdated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_inventory_product FOREIGN KEY (ProductID) 
        REFERENCES Products(ProductID) ON DELETE CASCADE,
    CONSTRAINT fk_inventory_warehouse FOREIGN KEY (WarehouseID) 
        REFERENCES Warehouses(WarehouseID) ON DELETE CASCADE,
    CONSTRAINT uk_inventory UNIQUE (ProductID, WarehouseID),
    CONSTRAINT chk_inventory_qty CHECK (QuantityOnHand >= 0),
    CONSTRAINT chk_reserved_qty CHECK (QuantityReserved >= 0)
);

-- =====================================================================
-- TABLE 6: EMPLOYEES
-- Purpose: Store employee information for access control
-- =====================================================================
CREATE TABLE Employees (
    EmployeeID INT PRIMARY KEY AUTO_INCREMENT,
    FirstName VARCHAR(50) NOT NULL,
    LastName VARCHAR(50) NOT NULL,
    Email VARCHAR(100) NOT NULL UNIQUE,
    PhoneNumber VARCHAR(20) NOT NULL,
    EmployeeRole VARCHAR(50) NOT NULL,
    WarehouseID INT,
    HireDate DATE NOT NULL,
    IsActive BOOLEAN DEFAULT TRUE,
    CreatedDate TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_employee_warehouse FOREIGN KEY (WarehouseID) 
        REFERENCES Warehouses(WarehouseID) ON DELETE SET NULL,
    CONSTRAINT chk_role CHECK (EmployeeRole IN ('Manager', 'Supervisor', 'Staff', 'Admin'))
);

-- =====================================================================
-- TABLE 7: STOCK MOVEMENTS (Transaction Log)
-- Purpose: Track all inventory transactions (in/out/adjustment)
-- =====================================================================
CREATE TABLE StockMovements (
    MovementID INT PRIMARY KEY AUTO_INCREMENT,
    ProductID INT NOT NULL,
    WarehouseID INT NOT NULL,
    MovementType VARCHAR(50) NOT NULL,
    Quantity INT NOT NULL,
    ReasonDescription TEXT,
    EmployeeID INT NOT NULL,
    MovementDate TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ReferenceNumber VARCHAR(100),
    Notes TEXT,
    CONSTRAINT fk_movement_product FOREIGN KEY (ProductID) 
        REFERENCES Products(ProductID) ON DELETE RESTRICT,
    CONSTRAINT fk_movement_warehouse FOREIGN KEY (WarehouseID) 
        REFERENCES Warehouses(WarehouseID) ON DELETE RESTRICT,
    CONSTRAINT fk_movement_employee FOREIGN KEY (EmployeeID) 
        REFERENCES Employees(EmployeeID) ON DELETE RESTRICT,
    CONSTRAINT chk_movement_type CHECK (MovementType IN ('Inbound', 'Outbound', 'Adjustment', 'Return', 'Damage')),
    CONSTRAINT chk_movement_qty CHECK (Quantity > 0)
);

-- =====================================================================
-- TABLE 8: PURCHASE ORDERS
-- Purpose: Track orders placed with suppliers
-- =====================================================================
CREATE TABLE PurchaseOrders (
    OrderID INT PRIMARY KEY AUTO_INCREMENT,
    SupplierID INT NOT NULL,
    OrderDate DATE NOT NULL,
    DeliveryDate DATE,
    TotalAmount DECIMAL(12, 2) NOT NULL,
    OrderStatus VARCHAR(50) NOT NULL,
    EmployeeID INT NOT NULL,
    Notes TEXT,
    CreatedDate TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UpdatedDate TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_order_supplier FOREIGN KEY (SupplierID) 
        REFERENCES Suppliers(SupplierID) ON DELETE RESTRICT,
    CONSTRAINT fk_order_employee FOREIGN KEY (EmployeeID) 
        REFERENCES Employees(EmployeeID) ON DELETE RESTRICT,
    CONSTRAINT chk_order_status CHECK (OrderStatus IN ('Pending', 'Confirmed', 'Shipped', 'Delivered', 'Cancelled')),
    CONSTRAINT chk_delivery_date CHECK (DeliveryDate IS NULL OR DeliveryDate >= OrderDate),
    CONSTRAINT chk_amount CHECK (TotalAmount > 0)
);

-- =====================================================================
-- TABLE 9: PURCHASE ORDER ITEMS
-- Purpose: Line items for purchase orders (One-to-Many with PurchaseOrders)
-- =====================================================================
CREATE TABLE PurchaseOrderItems (
    OrderItemID INT PRIMARY KEY AUTO_INCREMENT,
    OrderID INT NOT NULL,
    ProductID INT NOT NULL,
    QuantityOrdered INT NOT NULL,
    UnitPrice DECIMAL(10, 2) NOT NULL,
    LineTotal DECIMAL(12, 2) GENERATED ALWAYS AS (QuantityOrdered * UnitPrice) STORED,
    QuantityReceived INT DEFAULT 0,
    CONSTRAINT fk_orderitem_order FOREIGN KEY (OrderID) 
        REFERENCES PurchaseOrders(OrderID) ON DELETE CASCADE,
    CONSTRAINT fk_orderitem_product FOREIGN KEY (ProductID) 
        REFERENCES Products(ProductID) ON DELETE RESTRICT,
    CONSTRAINT chk_qty_ordered CHECK (QuantityOrdered > 0),
    CONSTRAINT chk_qty_received CHECK (QuantityReceived >= 0 AND QuantityReceived <= QuantityOrdered)
);

-- =====================================================================
-- TABLE 10: AUDIT TRAIL
-- Purpose: Log all critical system changes for compliance and auditing
-- =====================================================================
CREATE TABLE AuditTrail (
    AuditID INT PRIMARY KEY AUTO_INCREMENT,
    TableName VARCHAR(100) NOT NULL,
    OperationType VARCHAR(50) NOT NULL,
    RecordID INT,
    OldValue TEXT,
    NewValue TEXT,
    EmployeeID INT,
    ChangeDate TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    IPAddress VARCHAR(45),
    CONSTRAINT fk_audit_employee FOREIGN KEY (EmployeeID) 
        REFERENCES Employees(EmployeeID) ON DELETE SET NULL,
    CONSTRAINT chk_operation_type CHECK (OperationType IN ('INSERT', 'UPDATE', 'DELETE'))
);

-- =====================================================================
-- INDEXES FOR PERFORMANCE OPTIMIZATION
-- =====================================================================
CREATE INDEX idx_products_category ON Products(CategoryID);
CREATE INDEX idx_products_supplier ON Products(SupplierID);
CREATE INDEX idx_products_sku ON Products(SKU);
CREATE INDEX idx_inventory_product ON Inventory(ProductID);
CREATE INDEX idx_inventory_warehouse ON Inventory(WarehouseID);
CREATE INDEX idx_inventory_available ON Inventory(AvailableQuantity);
CREATE INDEX idx_movements_date ON StockMovements(MovementDate);
CREATE INDEX idx_movements_product ON StockMovements(ProductID);
CREATE INDEX idx_movements_warehouse ON StockMovements(WarehouseID);
CREATE INDEX idx_orders_supplier ON PurchaseOrders(SupplierID);
CREATE INDEX idx_orders_status ON PurchaseOrders(OrderStatus);
CREATE INDEX idx_orderitems_order ON PurchaseOrderItems(OrderID);
CREATE INDEX idx_audit_table ON AuditTrail(TableName);
CREATE INDEX idx_audit_date ON AuditTrail(ChangeDate);
CREATE INDEX idx_employees_warehouse ON Employees(WarehouseID);

-- =====================================================================
-- SAMPLE DATA INSERTION FOR TESTING
-- =====================================================================

-- Insert Product Categories
INSERT INTO ProductCategories (CategoryName, Description) VALUES
('Electronics', 'Electronic devices and components'),
('Tools', 'Hand tools and power tools'),
('Safety Equipment', 'Personal protective equipment'),
('Office Supplies', 'Stationery and office materials'),
('Maintenance', 'Cleaning and maintenance supplies');

-- Insert Suppliers
INSERT INTO Suppliers (SupplierName, ContactPerson, Email, Phone, Address, City, State, ZipCode, Country, PaymentTerms, IsActive) VALUES
('Global Electronics Co.', 'John Smith', 'john.smith@globalelec.com', '15551234567', '123 Tech Drive', 'San Jose', 'CA', '95110', 'USA', 'Net 30', TRUE),
('Industrial Tools Inc.', 'Maria Garcia', 'maria@industrialtools.com', '15559876543', '456 Tool Street', 'Chicago', 'IL', '60601', 'USA', 'Net 45', TRUE),
('Safety First Ltd.', 'Robert Johnson', 'robert@safetyfirst.com', '15555555555', '789 Protection Ave', 'New York', 'NY', '10001', 'USA', 'Net 30', TRUE),
('Office Max Wholesale', 'Sarah Williams', 'sarah@officemax.com', '15552222222', '321 Business Blvd', 'Los Angeles', 'CA', '90001', 'USA', 'Net 60', TRUE),
('Quick Supplies Corp.', 'Mike Chen', 'mike@quicksupplies.com', '15553333333', '654 Fast Lane', 'Seattle', 'WA', '98101', 'USA', 'Net 14', TRUE);

-- Insert Warehouses
INSERT INTO Warehouses (WarehouseName, Location, City, State, ZipCode, Capacity, CurrentUtilization, ManagerName, PhoneNumber, IsActive) VALUES
('Main Warehouse', '100 Logistics Drive', 'Dallas', 'TX', '75201', 50000, 35000, 'David Brown', '15551111111', TRUE),
('West Coast Hub', '200 Pacific Road', 'Los Angeles', 'CA', '90001', 40000, 28000, 'Emily Davis', '15552222222', TRUE),
('East Coast Center', '300 Atlantic Street', 'New York', 'NY', '10001', 35000, 25000, 'James Wilson', '15553333333', TRUE),
('Regional Distribution', '400 Regional Way', 'Chicago', 'IL', '60601', 30000, 18000, 'Lisa Anderson', '15554444444', TRUE);

-- Insert Products
INSERT INTO Products (ProductName, SKU, Description, CategoryID, SupplierID, UnitPrice, ReorderLevel, ReorderQuantity, ManufactureDate, ExpiryDate, IsActive) VALUES
('Laptop Computer', 'SKU-ELEC-001', 'High-performance laptop 16GB RAM', 1, 1, 1200.00, 10, 20, '2025-01-15', NULL, TRUE),
('Monitor 27 inch', 'SKU-ELEC-002', 'Professional 4K monitor', 1, 1, 450.00, 15, 30, '2025-01-10', NULL, TRUE),
('Power Drill Pro', 'SKU-TOOL-001', 'Cordless power drill 20V', 2, 2, 89.99, 20, 50, '2024-11-01', NULL, TRUE),
('Safety Helmet', 'SKU-SAFE-001', 'ANSI certified hard hat', 3, 3, 25.00, 50, 100, '2024-10-15', '2026-10-15', TRUE),
('First Aid Kit', 'SKU-SAFE-002', 'Complete workplace first aid kit', 3, 3, 45.00, 25, 50, '2024-09-01', '2027-09-01', TRUE),
('Office Chair', 'SKU-OFFC-001', 'Ergonomic office chair', 4, 4, 250.00, 15, 30, '2024-12-01', NULL, TRUE),
('Desk Lamp LED', 'SKU-OFFC-002', 'Energy-efficient LED desk lamp', 4, 4, 35.00, 30, 60, '2025-01-05', NULL, TRUE),
('Floor Cleaner', 'SKU-MAINT-001', 'Industrial floor cleaner 5L', 5, 5, 28.50, 20, 40, '2024-08-01', '2026-08-01', TRUE);

-- Insert Employees
INSERT INTO Employees (FirstName, LastName, Email, PhoneNumber, EmployeeRole, WarehouseID, HireDate, IsActive) VALUES
('Michael', 'Thompson', 'michael.thompson@inventory.com', '15551234567', 'Admin', 1, '2020-01-15', TRUE),
('Jennifer', 'Martinez', 'jennifer.martinez@inventory.com', '15559876543', 'Manager', 1, '2021-03-20', TRUE),
('Robert', 'Lee', 'robert.lee@inventory.com', '15555555555', 'Supervisor', 2, '2022-06-10', TRUE),
('Sandra', 'Jackson', 'sandra.jackson@inventory.com', '15552222222', 'Staff', 1, '2023-01-05', TRUE),
('David', 'Miller', 'david.miller@inventory.com', '15553333333', 'Staff', 2, '2023-09-12', TRUE),
('Amanda', 'White', 'amanda.white@inventory.com', '15554444444', 'Supervisor', 3, '2021-11-30', TRUE);

-- Insert Inventory Records
INSERT INTO Inventory (ProductID, WarehouseID, QuantityOnHand, QuantityReserved) VALUES
(1, 1, 100, 20),   -- Laptops: 100 on hand, 20 reserved at Main Warehouse
(1, 2, 75, 15),    -- Laptops at West Coast
(2, 1, 150, 30),   -- Monitors at Main
(2, 3, 100, 10),   -- Monitors at East Coast
(3, 1, 200, 50),   -- Drills at Main
(3, 4, 80, 10),    -- Drills at Regional
(4, 1, 500, 100),  -- Safety Helmets at Main
(4, 2, 300, 50),   -- Helmets at West
(5, 1, 250, 30),   -- First Aid Kits at Main
(6, 2, 120, 20),   -- Office Chairs at West
(7, 1, 400, 100),  -- Desk Lamps at Main
(7, 3, 250, 50),   -- Lamps at East
(8, 4, 180, 40);   -- Floor Cleaner at Regional

-- Insert Stock Movements (Transaction History)
INSERT INTO StockMovements (ProductID, WarehouseID, MovementType, Quantity, ReasonDescription, EmployeeID, ReferenceNumber, Notes) VALUES
(1, 1, 'Inbound', 50, 'Purchase order PO-001 received', 2, 'PO-001-RCV', 'Delivery from Global Electronics'),
(1, 1, 'Outbound', 30, 'Sale to customer ABC Corp', 4, 'SO-1001', 'Customer order'),
(3, 1, 'Adjustment', 5, 'Inventory count variance', 3, 'ADJ-2025-001', 'Physical count adjustment'),
(4, 1, 'Inbound', 100, 'Purchase order PO-002 received', 2, 'PO-002-RCV', 'Delivery from Safety First'),
(7, 1, 'Outbound', 50, 'Bulk sale to XYZ Office', 5, 'SO-1002', 'Large order');

-- Insert Purchase Orders
INSERT INTO PurchaseOrders (SupplierID, OrderDate, DeliveryDate, TotalAmount, OrderStatus, EmployeeID, Notes) VALUES
(1, '2025-11-01', '2025-11-10', 6000.00, 'Delivered', 2, 'Bulk electronics order'),
(2, '2025-11-05', '2025-11-15', 2000.00, 'Shipped', 2, 'Tool replenishment'),
(3, '2025-11-06', NULL, 1500.00, 'Confirmed', 2, 'Safety equipment order'),
(4, '2025-11-08', NULL, 800.00, 'Pending', 2, 'Office supplies restocking'),
(5, '2025-11-09', NULL, 950.00, 'Pending', 3, 'Maintenance supplies');

-- Insert Purchase Order Items
INSERT INTO PurchaseOrderItems (OrderID, ProductID, QuantityOrdered, UnitPrice, QuantityReceived) VALUES
(1, 1, 50, 1200.00, 50),      -- 50 laptops ordered, all received
(1, 2, 100, 450.00, 100),     -- 100 monitors ordered, all received
(2, 3, 60, 89.99, 60),        -- 60 drills ordered, all received
(3, 4, 200, 25.00, 0),        -- 200 helmets ordered, not yet received
(3, 5, 100, 45.00, 0),        -- 100 first aid kits ordered, not yet received
(4, 6, 50, 250.00, 0),        -- 50 chairs ordered
(4, 7, 100, 35.00, 0),        -- 100 lamps ordered
(5, 8, 80, 28.50, 0);         -- 80 cleaners ordered

-- =====================================================================
-- USEFUL VERIFICATION QUERIES
-- =====================================================================

-- Query 1: Check low-stock products (below reorder level)
-- SELECT p.ProductID, p.ProductName, p.SKU, i.WarehouseID, i.AvailableQuantity, p.ReorderLevel
-- FROM Products p
-- JOIN Inventory i ON p.ProductID = i.ProductID
-- WHERE i.AvailableQuantity < p.ReorderLevel
-- ORDER BY p.ProductName;

-- Query 2: Get all pending purchase orders
-- SELECT o.OrderID, s.SupplierName, o.OrderDate, o.TotalAmount, o.OrderStatus, e.FirstName
-- FROM PurchaseOrders o
-- JOIN Suppliers s ON o.SupplierID = s.SupplierID
-- JOIN Employees e ON o.EmployeeID = e.EmployeeID
-- WHERE o.OrderStatus = 'Pending'
-- ORDER BY o.OrderDate;

-- Query 3: Inventory by warehouse and category
-- SELECT w.WarehouseName, pc.CategoryName, p.ProductName, i.QuantityOnHand, 
--        i.QuantityReserved, i.AvailableQuantity
-- FROM Inventory i
-- JOIN Products p ON i.ProductID = p.ProductID
-- JOIN ProductCategories pc ON p.CategoryID = pc.CategoryID
-- JOIN Warehouses w ON i.WarehouseID = w.WarehouseID
-- ORDER BY w.WarehouseName, pc.CategoryName;

-- Query 4: Stock movement history for tracking
-- SELECT sm.MovementID, p.ProductName, w.WarehouseName, sm.MovementType,
--        sm.Quantity, CONCAT(e.FirstName, ' ', e.LastName) as Employee, sm.MovementDate
-- FROM StockMovements sm
-- JOIN Products p ON sm.ProductID = p.ProductID
-- JOIN Warehouses w ON sm.WarehouseID = w.WarehouseID
-- JOIN Employees e ON sm.EmployeeID = e.EmployeeID
-- ORDER BY sm.MovementDate DESC
-- LIMIT 20;

-- Query 5: Total inventory value by warehouse
-- SELECT w.WarehouseName, 
--        SUM(i.QuantityOnHand * p.UnitPrice) as TotalValue,
--        SUM(i.AvailableQuantity * p.UnitPrice) as AvailableValue
-- FROM Inventory i
-- JOIN Products p ON i.ProductID = p.ProductID
-- JOIN Warehouses w ON i.WarehouseID = w.WarehouseID
-- GROUP BY w.WarehouseID, w.WarehouseName
-- ORDER BY TotalValue DESC;

-- =====================================================================
-- END OF INVENTORY TRACKING SYSTEM DATABASE SETUP
-- =====================================================================
