USE btbuoi18_1;
#1
CREATE TRIGGER trg_beforeinsert_sinhvien_checktuoi
BEFORE INSERT ON sinhvien
FOR EACH ROW
BEGIN
    IF TIMESTAMPDIFF(YEAR, NEW.ngaysinh, CURRENT_DATE()) < 18 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Sinh vien phai tu 18 tuoi tro len';
    END IF;
END;

#2 
CREATE TRIGGER trg_afterinsert_chitiethoadon_capnhattonkho
AFTER INSERT ON chitiethoadon
FOR EACH ROW
BEGIN
    UPDATE sanpham
    SET soluong = soluong - NEW.soluong
    WHERE masp = NEW.masp;
END;

#3
CREATE TRIGGER trg_afterupdate_nhanvien_logluong
AFTER UPDATE ON nhanvien
FOR EACH ROW
BEGIN
    IF OLD.luong <> NEW.luong THEN
        INSERT INTO lichsuluong (manv, luongcu, luongmoi, ngaycapnhat)
        VALUES (NEW.manv, OLD.luong, NEW.luong, NOW());
    END IF;
END;

#4
CREATE TRIGGER trg_beforedelete_lop_checksinhvien
BEFORE DELETE ON lop
FOR EACH ROW
BEGIN
    DECLARE sv_count INT;
    
    SELECT COUNT(*) INTO sv_count 
    FROM sinhvien 
    WHERE malop = OLD.malop;
    
    IF sv_count > 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Khong the xoa lop vi sinh vien van con trong lop';
    END IF;
END;

#5
CREATE TRIGGER trg_afterinsert_nhanvien_autousername
AFTER INSERT ON nhanvien
FOR EACH ROW
BEGIN
    DECLARE new_username VARCHAR(255);
    SET new_username = LOWER(REPLACE(NEW.HoTen, ' ', ''));
    
    INSERT INTO accounts (manv, username)
    VALUES (NEW.manv, new_username);
END;

#6
CREATE TRIGGER trg_beforeinsert_loginhistory_settime
BEFORE INSERT ON loginhistory
FOR EACH ROW
BEGIN
    SET NEW.logintime = NOW();
END;

#7
CREATE INDEX idx_sinhvien_hoten ON sinhvien(hoten);

#8
CREATE INDEX idx_chitiethoadon_mahd_masp ON chitiethoadon(mahd, masp);

#9
CREATE UNIQUE INDEX idx_users_email ON users(email);

#10
EXPLAIN ANALYZE 
SELECT * FROM hoadon 
WHERE ngaytao >= '2026-01-01' AND ngaytao <= '2026-12-31';

CREATE INDEX idx_hoadon_ngaytao ON hoadon(ngaytao);

EXPLAIN ANALYZE 
SELECT * FROM hoadon 
WHERE ngaytao >= '2026-01-01' AND ngaytao <= '2026-12-31';

#11
CREATE VIEW vw_tonghopdiemsv AS
SELECT 
    sv.masv, 
    sv.hoten, 
    mh.tenmh, 
    d.diemso,
    CASE 
        WHEN d.diemso >= 8.5 THEN 'A'
        WHEN d.diemso >= 7.0 THEN 'B'
        WHEN d.diemso >= 5.5 THEN 'C'
        WHEN d.diemso >= 4.0 THEN 'D'
        ELSE 'F' 
    END AS diemchu
FROM sinhvien sv
JOIN diem d ON sv.masv = d.masv
JOIN monhoc mh ON d.mamh = mh.mamh;

#12
CREATE VIEW vw_top10sanphambanchay AS
SELECT 
    sp.masp, 
    sp.tensp, sp
    SUM(ct.soluong) AS tongsoluongban
FROM sanpham sp
JOIN chitiethoadon ct ON sp.masp = ct.ma
GROUP BY sp.masp, sp.tensp
ORDER BY tongsoluongban DESC
LIMIT 10;

#13
CREATE VIEW vw_danhsachsinhvienkhoa AS
SELECT 
    sv.masv, 
    sv.hoten, 
    l.tenlop, 
    k.tenkhoa
FROM sinhvien sv
JOIN lop l ON sv.malop = l.malop
JOIN khoa k ON l.makhoa = k.makhoa;

#14
CREATE VIEW vw_luongnhanviensauthue AS
SELECT 
    hoten, 
    luong AS luonggoc, 
    (luong * 0.9) AS luongsauthue
FROM nhanvien;

#15
DELIMITER //

CREATE PROCEDURE addstudent(
    IN p_masv VARCHAR(20),
    IN p_hoten VARCHAR(100),
    IN p_ngaysinh DATE,
    IN p_malop VARCHAR(20)
)
BEGIN
    DECLARE sv_exist INT;
    DECLARE lop_exist INT;

    SELECT COUNT(*) INTO sv_exist FROM sinhvien WHERE masv = p_masv;

    SELECT COUNT(*) INTO lop_exist FROM lop WHERE malop = p_malop;

    IF sv_exist > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lỗi: Mã sinh viên đã tồn tại.';
    ELSEIF lop_exist = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lỗi: Mã lớp không tồn tại.';
    ELSE
        INSERT INTO sinhvien (masv, hoten, ngaysinh, malop)
        VALUES (p_masv, p_hoten, p_ngaysinh, p_malop);
    END IF;
END //

DELIMITER ;

#16
DELIMITER //

CREATE PROCEDURE updatesalarypercent(
    IN p_manv VARCHAR(20),
    IN p_percent_increase DECIMAL(5,2)
)
BEGIN
    UPDATE nhanvien
    SET luong = luong * (1 + p_percent_increase / 100)
    WHERE manv = p_manv;
END //

DELIMITER ;

#17
DELIMITER //

CREATE FUNCTION tinhtuoi(p_ngaysinh DATE) 
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE v_tuoi INT;
    
    SET v_tuoi = TIMESTAMPDIFF(YEAR, p_ngaysinh, CURDATE());
    
    RETURN v_tuoi;
END //

DELIMITER ;

#18
DELIMITER //

CREATE FUNCTION tinhgpa(p_masv VARCHAR(20)) 
RETURNS DECIMAL(4,2)
READS SQL DATA
BEGIN
    DECLARE v_gpa DECIMAL(4,2);
    
    SELECT SUM(d.diemso * mh.tinchi) / SUM(mh.tinchi) INTO v_gpa
    FROM diem d
    JOIN monhoc mh ON d.mamh = mh.mamh
    WHERE d.masv = p_masv;
    
    IF v_gpa IS NULL THEN
        SET v_gpa = 0.00;
    END IF;
    
    RETURN v_gpa;
END //

DELIMITER ;

