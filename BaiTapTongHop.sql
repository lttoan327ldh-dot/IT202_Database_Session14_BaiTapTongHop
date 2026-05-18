USE RikkeiClinicDB;

DROP PROCEDURE IF EXISTS ProcessEquipmentPurchase;

DELIMITER //

CREATE PROCEDURE ProcessEquipmentPurchase(
    IN p_patient_id INT,
    IN p_product_id INT,
    IN p_quantity INT,
    OUT p_status_message VARCHAR(255)
)
BEGIN
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(18,2);
    DECLARE v_total_cost DECIMAL(18,2);
    DECLARE v_balance DECIMAL(18,2);
    DECLARE v_wallet_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_message = 'Loi: He thong gap su co trong qua trinh giao dich';
    END;

    SELECT status, balance INTO v_wallet_status, v_balance
    FROM Wallets
    WHERE patient_id = p_patient_id;

    IF v_wallet_status = 'Inactive' THEN
        SET p_status_message = 'Thất bại: Ví đang bị khóa';
    ELSE
        SELECT stock, price INTO v_stock, v_price
        FROM Products
        WHERE product_id = p_product_id;

        IF p_quantity > v_stock THEN
            SET p_status_message = 'Thất bại: Kho không đủ sản phẩm';
        ELSE
            SET v_total_cost = p_quantity * v_price;

            IF v_total_cost > v_balance THEN
                SET p_status_message = 'Thất bại: Số dư ví không đủ';
            ELSE
                START TRANSACTION;

                UPDATE Products
                SET stock = stock - p_quantity
                WHERE product_id = p_product_id;

                UPDATE Wallets
                SET balance = balance - v_total_cost
                WHERE patient_id = p_patient_id;

                COMMIT;
                SET p_status_message = 'Thành công: Đã xử lý đơn hàng';
            END IF;
        END IF;
    END IF;
END //

DELIMITER ;

CALL ProcessEquipmentPurchase(1, 2, 1, @status_success);
SELECT @status_success AS StatusMessage;

CALL ProcessEquipmentPurchase(1, 1, 50, @status_out_of_stock);
SELECT @status_out_of_stock AS StatusMessage;

CALL ProcessEquipmentPurchase(2, 2, 1, @status_insufficient_funds);
SELECT @status_insufficient_funds AS StatusMessage;

CALL ProcessEquipmentPurchase(3, 2, 1, @status_locked_account);
SELECT @status_locked_account AS StatusMessage;