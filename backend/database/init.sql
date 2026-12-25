-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Dec 25, 2026 at 09:09 PM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `nabd_amhl`
--

-- --------------------------------------------------------

--
-- Table structure for table `auditlog`
--

CREATE TABLE `auditlog` (
  `AuditId` bigint(20) NOT NULL,
  `UserId` int(11) DEFAULT NULL,
  `Action` varchar(50) NOT NULL,
  `EntityName` varchar(50) DEFAULT NULL,
  `EntityId` int(11) DEFAULT NULL,
  `OldValue` text DEFAULT NULL,
  `NewValue` text DEFAULT NULL,
  `IpAddress` varchar(45) DEFAULT NULL,
  `UserAgent` varchar(300) DEFAULT NULL,
  `CreatedAt` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `categories`
--

CREATE TABLE `categories` (
  `CategoryId` int(11) NOT NULL,
  `CategoryName` varchar(100) NOT NULL,
  `Description` varchar(300) DEFAULT NULL,
  `IsActive` tinyint(1) NOT NULL DEFAULT 1,
  `CreatedAt` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `expenses`
--

CREATE TABLE `expenses` (
  `ExpenseId` int(11) NOT NULL,
  `ExpenseDate` date NOT NULL,
  `Category` varchar(50) NOT NULL,
  `Amount` decimal(18,2) NOT NULL,
  `Description` varchar(300) DEFAULT NULL,
  `UserId` int(11) NOT NULL,
  `CreatedAt` datetime NOT NULL DEFAULT current_timestamp()
) ;

-- --------------------------------------------------------

--
-- Table structure for table `importbatches`
--

CREATE TABLE `importbatches` (
  `BatchId` int(11) NOT NULL,
  `FileName` varchar(255) NOT NULL,
  `TotalRows` int(11) NOT NULL DEFAULT 0,
  `ImportedRows` int(11) NOT NULL DEFAULT 0,
  `FailedRows` int(11) NOT NULL DEFAULT 0,
  `Status` varchar(20) NOT NULL DEFAULT 'Pending',
  `ErrorMessage` text DEFAULT NULL,
  `UserId` int(11) NOT NULL,
  `ImportedAt` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `inventorymovements`
--

CREATE TABLE `inventorymovements` (
  `MovementId` int(11) NOT NULL,
  `ProductId` int(11) NOT NULL,
  `MovementType` varchar(20) NOT NULL,
  `Quantity` decimal(18,2) NOT NULL,
  `ReferenceType` varchar(30) DEFAULT NULL,
  `ReferenceId` int(11) DEFAULT NULL,
  `Notes` varchar(300) DEFAULT NULL,
  `UserId` int(11) NOT NULL,
  `MovementDate` datetime NOT NULL DEFAULT current_timestamp()
) ;

-- --------------------------------------------------------

--
-- Table structure for table `notifications`
--

CREATE TABLE `notifications` (
  `NotificationId` int(11) NOT NULL,
  `UserId` int(11) DEFAULT NULL,
  `Title` varchar(200) NOT NULL,
  `Body` varchar(1000) NOT NULL,
  `Channel` varchar(20) NOT NULL DEFAULT 'InApp',
  `Status` varchar(20) NOT NULL DEFAULT 'Pending',
  `CreatedAt` datetime NOT NULL DEFAULT current_timestamp(),
  `SentAt` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `productassociations`
--

CREATE TABLE `productassociations` (
  `AssociationId` int(11) NOT NULL,
  `AntecedentId` int(11) NOT NULL,
  `ConsequentId` int(11) NOT NULL,
  `Support` decimal(9,6) NOT NULL,
  `Confidence` decimal(9,6) NOT NULL,
  `Lift` decimal(9,6) NOT NULL,
  `GeneratedAt` datetime NOT NULL DEFAULT current_timestamp()
) ;

-- --------------------------------------------------------

--
-- Table structure for table `products`
--

CREATE TABLE `products` (
  `ProductId` int(11) NOT NULL,
  `SKU` varchar(50) NOT NULL,
  `ProductName` varchar(200) NOT NULL,
  `CategoryId` int(11) DEFAULT NULL,
  `Unit` varchar(30) NOT NULL DEFAULT 'قطعة',
  `CostPrice` decimal(18,2) NOT NULL DEFAULT 0.00,
  `SellingPrice` decimal(18,2) NOT NULL DEFAULT 0.00,
  `CurrentStock` decimal(18,2) NOT NULL DEFAULT 0.00,
  `MinStockLevel` decimal(18,2) NOT NULL DEFAULT 5.00,
  `Barcode` varchar(50) DEFAULT NULL,
  `IsActive` tinyint(1) NOT NULL DEFAULT 1,
  `CreatedAt` datetime NOT NULL DEFAULT current_timestamp(),
  `UpdatedAt` datetime DEFAULT NULL
) ;

-- --------------------------------------------------------

--
-- Table structure for table `roles`
--

CREATE TABLE `roles` (
  `RoleId` int(11) NOT NULL,
  `RoleName` varchar(50) NOT NULL,
  `Description` varchar(200) DEFAULT NULL,
  `CreatedAt` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `roles`
--

INSERT INTO `roles` (`RoleId`, `RoleName`, `Description`, `CreatedAt`) VALUES
(1, 'Owner', NULL, '2026-12-25 18:08:06'),
(2, 'Admin', NULL, '2026-12-25 19:42:51');

-- --------------------------------------------------------

--
-- Table structure for table `saleitems`
--

CREATE TABLE `saleitems` (
  `SaleItemId` int(11) NOT NULL,
  `SaleId` int(11) NOT NULL,
  `ProductId` int(11) NOT NULL,
  `Quantity` decimal(18,2) NOT NULL,
  `UnitPrice` decimal(18,2) NOT NULL,
  `CostPrice` decimal(18,2) NOT NULL,
  `Discount` decimal(18,2) NOT NULL DEFAULT 0.00,
  `LineTotal` decimal(18,2) GENERATED ALWAYS AS (`Quantity` * `UnitPrice` - `Discount`) STORED
) ;

-- --------------------------------------------------------

--
-- Table structure for table `sales`
--

CREATE TABLE `sales` (
  `SaleId` int(11) NOT NULL,
  `InvoiceNumber` varchar(30) NOT NULL,
  `UserId` int(11) NOT NULL,
  `CustomerName` varchar(150) DEFAULT NULL,
  `SaleDate` datetime NOT NULL DEFAULT current_timestamp(),
  `SubTotal` decimal(18,2) NOT NULL DEFAULT 0.00,
  `DiscountAmount` decimal(18,2) NOT NULL DEFAULT 0.00,
  `TaxAmount` decimal(18,2) NOT NULL DEFAULT 0.00,
  `TotalAmount` decimal(18,2) NOT NULL DEFAULT 0.00,
  `PaidAmount` decimal(18,2) NOT NULL DEFAULT 0.00,
  `ChangeAmount` decimal(18,2) NOT NULL DEFAULT 0.00,
  `PaymentMethod` varchar(20) NOT NULL DEFAULT 'نقدي',
  `Notes` varchar(500) DEFAULT NULL,
  `Status` varchar(20) NOT NULL DEFAULT 'مكتملة',
  `CreatedAt` datetime NOT NULL DEFAULT current_timestamp()
) ;

-- --------------------------------------------------------

--
-- Table structure for table `salesforecasts`
--

CREATE TABLE `salesforecasts` (
  `ForecastId` int(11) NOT NULL,
  `ForecastDate` date NOT NULL,
  `PredictedSales` decimal(18,2) NOT NULL,
  `LowerBound` decimal(18,2) DEFAULT NULL,
  `UpperBound` decimal(18,2) DEFAULT NULL,
  `ModelVersion` varchar(50) NOT NULL DEFAULT 'Prophet-1.0',
  `GeneratedAt` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `stockalerts`
--

CREATE TABLE `stockalerts` (
  `AlertId` int(11) NOT NULL,
  `ProductId` int(11) NOT NULL,
  `AlertType` varchar(30) NOT NULL,
  `Message` varchar(500) NOT NULL,
  `IsRead` tinyint(1) NOT NULL DEFAULT 0,
  `IsSent` tinyint(1) NOT NULL DEFAULT 0,
  `CreatedAt` datetime NOT NULL DEFAULT current_timestamp(),
  `ReadAt` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `systemsettings`
--

CREATE TABLE `systemsettings` (
  `SettingKey` varchar(100) NOT NULL,
  `SettingValue` text NOT NULL,
  `Description` varchar(300) DEFAULT NULL,
  `UpdatedAt` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `UserId` int(11) NOT NULL,
  `FullName` varchar(150) NOT NULL,
  `UserName` varchar(50) NOT NULL,
  `Email` varchar(150) DEFAULT NULL,
  `Phone` varchar(20) DEFAULT NULL,
  `ShopName` varchar(150) DEFAULT NULL,
  `PasswordHash` varchar(255) NOT NULL,
  `RoleId` int(11) NOT NULL,
  `IsActive` tinyint(1) NOT NULL DEFAULT 1,
  `LastLoginAt` datetime DEFAULT NULL,
  `CreatedAt` datetime NOT NULL DEFAULT current_timestamp(),
  `UpdatedAt` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`UserId`, `FullName`, `UserName`, `Email`, `Phone`, `ShopName`, `PasswordHash`, `RoleId`, `IsActive`, `LastLoginAt`, `CreatedAt`, `UpdatedAt`) VALUES
(1, 'أحمد محمد الفيتوري', 'owner', NULL, NULL, 'بقالة الأمانة', '$2y$10$/0xp1KJ3DIK1bNCaY/ozZOGkhSi9Fy.r4kyPAamSwIhAT2F/YsNqm', 1, 1, '2026-12-25 20:45:13', '2026-12-25 18:08:06', NULL);

--
-- Indexes for dumped tables
--

--
-- Indexes for table `auditlog`
--
ALTER TABLE `auditlog`
  ADD PRIMARY KEY (`AuditId`),
  ADD KEY `IX_AuditLog_UserId` (`UserId`),
  ADD KEY `IX_AuditLog_CreatedAt` (`CreatedAt`);

--
-- Indexes for table `categories`
--
ALTER TABLE `categories`
  ADD PRIMARY KEY (`CategoryId`),
  ADD UNIQUE KEY `CategoryName` (`CategoryName`);

--
-- Indexes for table `expenses`
--
ALTER TABLE `expenses`
  ADD PRIMARY KEY (`ExpenseId`),
  ADD KEY `FK_Expenses_Users` (`UserId`),
  ADD KEY `IX_Expenses_Date` (`ExpenseDate`);

--
-- Indexes for table `importbatches`
--
ALTER TABLE `importbatches`
  ADD PRIMARY KEY (`BatchId`),
  ADD KEY `FK_ImportBatches_Users` (`UserId`);

--
-- Indexes for table `inventorymovements`
--
ALTER TABLE `inventorymovements`
  ADD PRIMARY KEY (`MovementId`),
  ADD KEY `FK_InvMov_Users` (`UserId`),
  ADD KEY `IX_InvMov_ProductId` (`ProductId`),
  ADD KEY `IX_InvMov_Date` (`MovementDate`);

--
-- Indexes for table `notifications`
--
ALTER TABLE `notifications`
  ADD PRIMARY KEY (`NotificationId`),
  ADD KEY `FK_Notifications_Users` (`UserId`);

--
-- Indexes for table `productassociations`
--
ALTER TABLE `productassociations`
  ADD PRIMARY KEY (`AssociationId`),
  ADD KEY `FK_Assoc_Antecedent` (`AntecedentId`),
  ADD KEY `FK_Assoc_Consequent` (`ConsequentId`);

--
-- Indexes for table `products`
--
ALTER TABLE `products`
  ADD PRIMARY KEY (`ProductId`),
  ADD UNIQUE KEY `SKU` (`SKU`),
  ADD UNIQUE KEY `Barcode` (`Barcode`),
  ADD KEY `IX_Products_CategoryId` (`CategoryId`),
  ADD KEY `IX_Products_IsActive` (`IsActive`);

--
-- Indexes for table `roles`
--
ALTER TABLE `roles`
  ADD PRIMARY KEY (`RoleId`),
  ADD UNIQUE KEY `RoleName` (`RoleName`);

--
-- Indexes for table `saleitems`
--
ALTER TABLE `saleitems`
  ADD PRIMARY KEY (`SaleItemId`),
  ADD KEY `IX_SaleItems_SaleId` (`SaleId`),
  ADD KEY `IX_SaleItems_ProductId` (`ProductId`);

--
-- Indexes for table `sales`
--
ALTER TABLE `sales`
  ADD PRIMARY KEY (`SaleId`),
  ADD UNIQUE KEY `InvoiceNumber` (`InvoiceNumber`),
  ADD KEY `IX_Sales_SaleDate` (`SaleDate`),
  ADD KEY `IX_Sales_UserId` (`UserId`),
  ADD KEY `IX_Sales_Status` (`Status`);

--
-- Indexes for table `salesforecasts`
--
ALTER TABLE `salesforecasts`
  ADD PRIMARY KEY (`ForecastId`),
  ADD UNIQUE KEY `UQ_SalesForecasts_Date` (`ForecastDate`,`ModelVersion`);

--
-- Indexes for table `stockalerts`
--
ALTER TABLE `stockalerts`
  ADD PRIMARY KEY (`AlertId`),
  ADD KEY `IX_StockAlerts_ProductId` (`ProductId`),
  ADD KEY `IX_StockAlerts_IsRead` (`IsRead`);

--
-- Indexes for table `systemsettings`
--
ALTER TABLE `systemsettings`
  ADD PRIMARY KEY (`SettingKey`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`UserId`),
  ADD UNIQUE KEY `UserName` (`UserName`),
  ADD UNIQUE KEY `Email` (`Email`),
  ADD KEY `IX_Users_RoleId` (`RoleId`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `auditlog`
--
ALTER TABLE `auditlog`
  MODIFY `AuditId` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `categories`
--
ALTER TABLE `categories`
  MODIFY `CategoryId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `expenses`
--
ALTER TABLE `expenses`
  MODIFY `ExpenseId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `importbatches`
--
ALTER TABLE `importbatches`
  MODIFY `BatchId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `inventorymovements`
--
ALTER TABLE `inventorymovements`
  MODIFY `MovementId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `notifications`
--
ALTER TABLE `notifications`
  MODIFY `NotificationId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `productassociations`
--
ALTER TABLE `productassociations`
  MODIFY `AssociationId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `products`
--
ALTER TABLE `products`
  MODIFY `ProductId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `roles`
--
ALTER TABLE `roles`
  MODIFY `RoleId` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `saleitems`
--
ALTER TABLE `saleitems`
  MODIFY `SaleItemId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `sales`
--
ALTER TABLE `sales`
  MODIFY `SaleId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `salesforecasts`
--
ALTER TABLE `salesforecasts`
  MODIFY `ForecastId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `stockalerts`
--
ALTER TABLE `stockalerts`
  MODIFY `AlertId` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `UserId` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `auditlog`
--
ALTER TABLE `auditlog`
  ADD CONSTRAINT `FK_AuditLog_Users` FOREIGN KEY (`UserId`) REFERENCES `users` (`UserId`);

--
-- Constraints for table `expenses`
--
ALTER TABLE `expenses`
  ADD CONSTRAINT `FK_Expenses_Users` FOREIGN KEY (`UserId`) REFERENCES `users` (`UserId`);

--
-- Constraints for table `importbatches`
--
ALTER TABLE `importbatches`
  ADD CONSTRAINT `FK_ImportBatches_Users` FOREIGN KEY (`UserId`) REFERENCES `users` (`UserId`);

--
-- Constraints for table `inventorymovements`
--
ALTER TABLE `inventorymovements`
  ADD CONSTRAINT `FK_InvMov_Products` FOREIGN KEY (`ProductId`) REFERENCES `products` (`ProductId`),
  ADD CONSTRAINT `FK_InvMov_Users` FOREIGN KEY (`UserId`) REFERENCES `users` (`UserId`);

--
-- Constraints for table `notifications`
--
ALTER TABLE `notifications`
  ADD CONSTRAINT `FK_Notifications_Users` FOREIGN KEY (`UserId`) REFERENCES `users` (`UserId`);

--
-- Constraints for table `productassociations`
--
ALTER TABLE `productassociations`
  ADD CONSTRAINT `FK_Assoc_Antecedent` FOREIGN KEY (`AntecedentId`) REFERENCES `products` (`ProductId`),
  ADD CONSTRAINT `FK_Assoc_Consequent` FOREIGN KEY (`ConsequentId`) REFERENCES `products` (`ProductId`);

--
-- Constraints for table `products`
--
ALTER TABLE `products`
  ADD CONSTRAINT `FK_Products_Categories` FOREIGN KEY (`CategoryId`) REFERENCES `categories` (`CategoryId`);

--
-- Constraints for table `saleitems`
--
ALTER TABLE `saleitems`
  ADD CONSTRAINT `FK_SaleItems_Products` FOREIGN KEY (`ProductId`) REFERENCES `products` (`ProductId`),
  ADD CONSTRAINT `FK_SaleItems_Sales` FOREIGN KEY (`SaleId`) REFERENCES `sales` (`SaleId`) ON DELETE CASCADE;

--
-- Constraints for table `sales`
--
ALTER TABLE `sales`
  ADD CONSTRAINT `FK_Sales_Users` FOREIGN KEY (`UserId`) REFERENCES `users` (`UserId`);

--
-- Constraints for table `stockalerts`
--
ALTER TABLE `stockalerts`
  ADD CONSTRAINT `FK_StockAlerts_Products` FOREIGN KEY (`ProductId`) REFERENCES `products` (`ProductId`);

--
-- Constraints for table `users`
--
ALTER TABLE `users`
  ADD CONSTRAINT `FK_Users_Roles` FOREIGN KEY (`RoleId`) REFERENCES `roles` (`RoleId`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
