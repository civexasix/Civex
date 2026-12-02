DELIMITER //

CREATE TRIGGER trg_cliente_desactivar_usuarios
AFTER UPDATE ON clientes
FOR EACH ROW
BEGIN
    IF OLD.estado = 'activo' AND NEW.estado = 'inactivo' THEN
        UPDATE usuarios
        SET activo = 0
        WHERE cliente_id = NEW.id
          AND activo = 1;
    END IF;
END //

DELIMITER ;