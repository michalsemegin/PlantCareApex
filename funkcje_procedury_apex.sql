-- ============================================
-- UWIERZYTELNIANIE I UŻYTKOWNICY
-- ============================================

-- Walidacja logowania
CREATE OR REPLACE FUNCTION apex_authenticate(
    p_username IN VARCHAR2,
    p_password IN VARCHAR2
) RETURN BOOLEAN AS
    v_stored_hash VARCHAR2(200);
    v_input_hash VARCHAR2(200);
BEGIN
    SELECT password_hash INTO v_stored_hash
    FROM App_users
    WHERE LOWER(email) = LOWER(p_username);
    
    v_input_hash := hash_password(p_password, p_username);
    
    RETURN v_stored_hash = v_input_hash;
    
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN FALSE;
END apex_authenticate;
/

-- Rejestracja nowego użytkownika
CREATE OR REPLACE PROCEDURE register_user(
    p_email IN VARCHAR2,
    p_password IN VARCHAR2,
    p_first_name IN VARCHAR2,
    p_last_name IN VARCHAR2
) AS
    v_password_hash VARCHAR2(200);
BEGIN
    IF p_email IS NULL OR INSTR(p_email, '@') = 0 THEN
        RAISE_APPLICATION_ERROR(-20010, 'Invalid email address.');
    END IF;
    
    IF p_password IS NULL OR LENGTH(p_password) < 8 THEN
        RAISE_APPLICATION_ERROR(-20011, 'Password must be at least 8 characters long.');
    END IF;
    
    v_password_hash := hash_password(p_password, p_email);
    
    INSERT INTO App_users (email, password_hash, first_name, last_name)
    VALUES (LOWER(p_email), v_password_hash, p_first_name, p_last_name);
    
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20012, 'User with this email already exists.');
END register_user;
/

-- Aktualizuj dane użytkownika
CREATE OR REPLACE PROCEDURE update_user(
    p_email IN VARCHAR2,
    p_first_name IN VARCHAR2,
    p_last_name IN VARCHAR2
) AS
BEGIN
    UPDATE App_users 
    SET first_name = p_first_name, last_name = p_last_name
    WHERE email = LOWER(p_email);
    
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20013, 'User with email "' || p_email || '" does not exist.');
    END IF;
END update_user;
/

-- Zmień hasło użytkownika
CREATE OR REPLACE PROCEDURE change_password(
    p_email IN VARCHAR2,
    p_old_password IN VARCHAR2,
    p_new_password IN VARCHAR2
) AS
    v_is_valid BOOLEAN;
BEGIN
    v_is_valid := apex_authenticate(p_email, p_old_password);
    
    IF NOT v_is_valid THEN
        RAISE_APPLICATION_ERROR(-20014, 'Current password is incorrect.');
    END IF;
    
    IF p_new_password IS NULL OR LENGTH(p_new_password) < 8 THEN
        RAISE_APPLICATION_ERROR(-20011, 'Password must be at least 8 characters long.');
    END IF;
    
    UPDATE App_users 
    SET password_hash = hash_password(p_new_password, p_email)
    WHERE email = LOWER(p_email);
END change_password;
/

-- Usuń konto użytkownika (kaskadowo usuwa rośliny, zadania, itd.)
CREATE OR REPLACE PROCEDURE delete_user(
    p_email IN VARCHAR2
) AS
BEGIN
    DELETE FROM App_users WHERE email = LOWER(p_email);
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20013, 'User with email "' || p_email || '" does not exist.');
    END IF;
END delete_user;
/

-- ============================================
-- ZARZĄDZANIE ROŚLINAMI
-- ============================================

-- Dodaj nową roślinę
CREATE OR REPLACE PROCEDURE add_plant(
    p_nickname IN VARCHAR2,
    p_user_email IN VARCHAR2,
    p_species_name IN VARCHAR2 DEFAULT NULL,
    p_room_name IN VARCHAR2 DEFAULT NULL,
    p_soil_type IN VARCHAR2 DEFAULT NULL,
    p_pot_id IN NUMBER DEFAULT NULL,
    p_height_cm IN NUMBER DEFAULT NULL,
    p_plant_id OUT NUMBER
) AS
BEGIN
    INSERT INTO Plants (nickname, height_cm, status, user_email, species_name, room_name, soil_type, pot_id, added_at)
    VALUES (p_nickname, p_height_cm, 'Healthy', p_user_email, p_species_name, p_room_name, p_soil_type, p_pot_id, CURRENT_TIMESTAMP)
    RETURNING plant_id INTO p_plant_id;
    
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20006, 'Plant with name "' || p_nickname || '" already exists.');
END add_plant;
/

-- Pełna aktualizacja rośliny
CREATE OR REPLACE PROCEDURE update_plant(
    p_plant_id IN NUMBER,
    p_nickname IN VARCHAR2,
    p_height_cm IN NUMBER DEFAULT NULL,
    p_status IN VARCHAR2,
    p_species_name IN VARCHAR2 DEFAULT NULL,
    p_room_name IN VARCHAR2 DEFAULT NULL,
    p_soil_type IN VARCHAR2 DEFAULT NULL,
    p_pot_id IN NUMBER DEFAULT NULL
) AS
BEGIN
    UPDATE Plants 
    SET nickname = p_nickname,
        height_cm = p_height_cm,
        status = p_status,
        species_name = p_species_name,
        room_name = p_room_name,
        soil_type = p_soil_type,
        pot_id = p_pot_id
    WHERE plant_id = p_plant_id;
    
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20005, 'Plant with ID ' || p_plant_id || ' does not exist.');
    END IF;
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20006, 'Plant with name "' || p_nickname || '" already exists.');
END update_plant;
/

-- Usuń roślinę (kaskadowo usunie zadania, historię i powiadomienia)
CREATE OR REPLACE PROCEDURE delete_plant(
    p_plant_id IN NUMBER
) AS
BEGIN
    DELETE FROM Plants WHERE plant_id = p_plant_id;
    
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20005, 'Plant with ID ' || p_plant_id || ' does not exist.');
    END IF;
END delete_plant;
/

-- Sprawdź kompatybilność rośliny z pokojem (światło)
CREATE OR REPLACE FUNCTION check_room_compatibility(
    p_species_name IN VARCHAR2,
    p_room_name IN VARCHAR2
) RETURN VARCHAR2 AS
    v_species_light VARCHAR2(20);
    v_room_light VARCHAR2(20);
BEGIN
    SELECT light_requirements INTO v_species_light 
    FROM Species WHERE name = p_species_name;
    
    SELECT sunlight_level INTO v_room_light 
    FROM Rooms WHERE name = p_room_name;
    
    IF v_species_light = v_room_light THEN
        RETURN 'Perfect Match';
    ELSIF (v_species_light = 'Low' AND v_room_light = 'Medium') OR
          (v_species_light = 'Medium' AND v_room_light IN ('Low', 'High')) OR
          (v_species_light = 'High' AND v_room_light = 'Medium') THEN
        RETURN 'Acceptable';
    ELSE
        RETURN 'Unsuitable';
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 'No Data';
END check_room_compatibility;
/

-- ============================================
-- ZARZĄDZANIE ZADANIAMI
-- ============================================

-- Dodaj nowe zadanie dla rośliny
CREATE OR REPLACE PROCEDURE add_task(
    p_plant_id IN NUMBER,
    p_task_type IN VARCHAR2,
    p_planned_date IN TIMESTAMP,
    p_notes IN VARCHAR2 DEFAULT NULL
) AS
BEGIN
    INSERT INTO Tasks (task_type, planned_date, status, notes, plant_id)
    VALUES (p_task_type, p_planned_date, 'Pending', p_notes, p_plant_id);
    
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20002, 'Task of this type on this date already exists for this plant.');
END add_task;
/

-- Aktualizuj zadanie
CREATE OR REPLACE PROCEDURE update_task(
    p_task_id IN NUMBER,
    p_task_type IN VARCHAR2,
    p_planned_date IN TIMESTAMP,
    p_status IN VARCHAR2,
    p_notes IN VARCHAR2 DEFAULT NULL
) AS
BEGIN
    UPDATE Tasks 
    SET task_type = p_task_type,
        planned_date = p_planned_date,
        status = p_status,
        notes = p_notes
    WHERE task_id = p_task_id;
    
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Task with ID ' || p_task_id || ' does not exist.');
    END IF;
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20002, 'Task of this type on this date already exists for this plant.');
END update_task;
/

-- Generowanie zadania: podlewanie na podstawie wymagań gatunku
CREATE OR REPLACE PROCEDURE generate_watering_task (
    p_plant_id in NUMBER
) AS
    v_water_req VARCHAR2(20);
    v_interval NUMBER;
    v_nickname VARCHAR2(100);
    v_existing_count NUMBER;
BEGIN
    -- Sprawdź czy roślina istnieje i pobierz dane
    SELECT s.water_requirements, p.nickname
    INTO v_water_req, v_nickname
    FROM Plants p
    JOIN Species s ON p.species_name = s.name
    WHERE p.plant_id = p_plant_id;

    -- Sprawdź czy istnieje już aktywne zadanie podlewania
    SELECT COUNT(*) INTO v_existing_count
    FROM Tasks
    WHERE plant_id = p_plant_id
      AND task_type = 'Watering'
      AND status = 'Pending';
    
    IF v_existing_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20007, 'Watering task for plant "' || v_nickname || '" already exists.');
    END IF;

    -- Ustal interwał podlewania
    IF v_water_req = 'High' THEN
        v_interval := 3;
    ELSIF v_water_req = 'Medium' THEN
        v_interval := 7;
    ELSIF v_water_req = 'Low' THEN
        v_interval := 14;
    END IF;

    -- Dodaj nowe zadanie
    INSERT INTO Tasks (task_type, planned_date, status, notes, plant_id)
    VALUES ('Watering', CURRENT_TIMESTAMP + v_interval, 'Pending', 'Regular watering for ' || v_nickname, p_plant_id);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20005, 'Plant with ID ' || p_plant_id || ' does not exist.');
END generate_watering_task;
/

-- Oznacz zadanie jako wykonane i dodaj do historii
CREATE OR REPLACE PROCEDURE complete_task(
    p_task_id IN NUMBER
) AS
    v_plant_id NUMBER;
    v_task_type VARCHAR2(20);
BEGIN
    -- Dane zadania
    SELECT plant_id, task_type INTO v_plant_id, v_task_type
    FROM Tasks WHERE task_id = p_task_id;
    
    -- Dodanie wpisu do historii pielęgnacji
    INSERT INTO Care_histories (plant_id, task_type, performed_at)
    VALUES (v_plant_id, v_task_type, CURRENT_TIMESTAMP);

    -- Usuń zadanie
    DELETE FROM Tasks WHERE task_id = p_task_id;
    
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20001, 'Task with ID ' || p_task_id || ' does not exist.');
END complete_task;
/

-- Usuń zadanie
CREATE OR REPLACE PROCEDURE delete_task(
    p_task_id IN NUMBER
) AS
BEGIN
    DELETE FROM Tasks WHERE task_id = p_task_id;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Task with ID ' || p_task_id || ' does not exist.');
    END IF;
END delete_task;
/

-- Aktualizacja statusu przeterminowanych zadań na 'Missed'
CREATE OR REPLACE PROCEDURE update_missed_tasks AS
BEGIN
    UPDATE Tasks 
    SET status = 'Missed' 
    WHERE status = 'Pending' AND planned_date < CURRENT_TIMESTAMP;
END update_missed_tasks;
/

-- ============================================
-- POWIADOMIENIA
-- ============================================

-- Tworzenie powiadomienia, gdy powstaje nowe zadanie
CREATE OR REPLACE TRIGGER trg_create_notification
AFTER INSERT ON Tasks
FOR EACH ROW
BEGIN
    INSERT INTO Notifications (task_id, sent_at, read_status, message)
    VALUES (:NEW.task_id, CURRENT_TIMESTAMP, 'N', 'Przypomnienie: ' || :NEW.task_type || ' zaplanowane na ' || TO_CHAR(:NEW.planned_date, 'DD.MM.YYYY'));
END;
/

-- Generowanie powiadomień o nadchodzących zadaniach
CREATE OR REPLACE PROCEDURE generate_notifications(
    p_hours_before IN NUMBER DEFAULT 24
) AS
BEGIN
    INSERT INTO Notifications (task_id, message, sent_at)
    SELECT 
        t.task_id,
        'Przypomnienie: ' || t.task_type || ' zaplanowane na ' || 
            TO_CHAR(t.planned_date, 'DD.MM.YYYY'),
        CURRENT_TIMESTAMP
    FROM Tasks t
    WHERE t.status = 'Pending' 
      AND t.planned_date BETWEEN CURRENT_TIMESTAMP 
                             AND CURRENT_TIMESTAMP + (p_hours_before/24)
      AND NOT EXISTS (
          SELECT 1 FROM Notifications n 
          WHERE n.task_id = t.task_id 
            AND n.sent_at > CURRENT_TIMESTAMP - 1
      );
    
    COMMIT;
END generate_notifications;
/

-- Oznaczenie powiadomienia jako przeczytane
CREATE OR REPLACE PROCEDURE mark_notification_read(
    p_notification_id IN NUMBER
) AS
BEGIN
    UPDATE Notifications 
    SET read_status = 'Y' 
    WHERE notification_id = p_notification_id;
    
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20003, 'Notification with ID ' || p_notification_id || ' does not exist.');
    END IF;
END mark_notification_read;
/

-- Oznaczenie wszystkich powiadomień użytkownika jako przeczytane
CREATE OR REPLACE PROCEDURE mark_all_notifications_read(
    p_user_email IN VARCHAR2
) AS
BEGIN
    UPDATE Notifications n
    SET n.read_status = 'Y'
    WHERE n.read_status = 'N'
      AND EXISTS (
          SELECT 1 FROM Tasks t
          JOIN Plants p ON t.plant_id = p.plant_id
          WHERE t.task_id = n.task_id AND p.user_email = p_user_email
      );
END mark_all_notifications_read;
/

-- Usunięcie powiadomienia
CREATE OR REPLACE PROCEDURE delete_notification(
    p_notification_id IN NUMBER
) AS
BEGIN
    DELETE FROM Notifications WHERE notification_id = p_notification_id;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20003, 'Notification with ID ' || p_notification_id || ' does not exist.');
    END IF;
END delete_notification;
/

-- Usunięcie wszystkich przeczytanych powiadomień użytkownika
CREATE OR REPLACE PROCEDURE delete_read_notifications(
    p_user_email IN VARCHAR2
) AS
BEGIN
    DELETE FROM Notifications n
    WHERE n.read_status = 'Y'
      AND EXISTS (
          SELECT 1 FROM Tasks t
          JOIN Plants p ON t.plant_id = p.plant_id
          WHERE t.task_id = n.task_id AND p.user_email = p_user_email
      );
END delete_read_notifications;
/

-- Liczba nieprzeczytanych powiadomień użytkownika
CREATE OR REPLACE FUNCTION get_unread_notifications_count(
    p_user_email IN VARCHAR2
) RETURN NUMBER AS
    v_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM Notifications n
    JOIN Tasks t ON n.task_id = t.task_id
    JOIN Plants p ON t.plant_id = p.plant_id
    WHERE p.user_email = p_user_email AND n.read_status = 'N';
    
    RETURN v_count;
END get_unread_notifications_count;
/

-- ============================================
-- SPECIES
-- ============================================

-- Dodanie nowego gatunku
CREATE OR REPLACE PROCEDURE add_species(
    p_name IN VARCHAR2,
    p_light_requirements IN VARCHAR2,
    p_water_requirements IN VARCHAR2,
    p_difficulty IN VARCHAR2
) AS
BEGIN
    INSERT INTO Species (name, light_requirements, water_requirements, difficulty)
    VALUES (p_name, p_light_requirements, p_water_requirements, p_difficulty);
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20023, 'Species with name "' || p_name || '" already exists.');
END add_species;
/

-- Aktualizacja gatunku
CREATE OR REPLACE PROCEDURE update_species(
    p_name IN VARCHAR2,
    p_light_requirements IN VARCHAR2,
    p_water_requirements IN VARCHAR2,
    p_difficulty IN VARCHAR2
) AS
BEGIN
    UPDATE Species 
    SET light_requirements = p_light_requirements,
        water_requirements = p_water_requirements,
        difficulty = p_difficulty
    WHERE name = p_name;
    
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20024, 'Species "' || p_name || '" does not exist.');
    END IF;
END update_species;
/

-- Usunięcie gatunku
CREATE OR REPLACE PROCEDURE delete_species(
    p_name IN VARCHAR2
) AS
BEGIN
    DELETE FROM Species WHERE name = p_name;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20024, 'Species "' || p_name || '" does not exist.');
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -2292 THEN
            RAISE_APPLICATION_ERROR(-20025, 'Cannot delete species - there are plants of this species.');
        ELSE
            RAISE;
        END IF;
END delete_species;
/

-- ============================================
-- SOILS
-- ============================================

-- Dodanie nowego podłoża
CREATE OR REPLACE PROCEDURE add_soil(
    p_type IN VARCHAR2,
    p_drainage IN CHAR DEFAULT 'Y',
    p_description IN VARCHAR2 DEFAULT NULL
) AS
BEGIN
    INSERT INTO Soils (type, drainage, description)
    VALUES (p_type, p_drainage, p_description);
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20031, 'Soil type "' || p_type || '" already exists.');
END add_soil;
/

-- Aktualizacja podłoża
CREATE OR REPLACE PROCEDURE update_soil(
    p_type IN VARCHAR2,
    p_drainage IN CHAR,
    p_description IN VARCHAR2
) AS
BEGIN
    UPDATE Soils 
    SET drainage = p_drainage, description = p_description
    WHERE type = p_type;
    
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20032, 'Soil type "' || p_type || '" does not exist.');
    END IF;
END update_soil;
/

-- Usunięcie podłoża
CREATE OR REPLACE PROCEDURE delete_soil(
    p_type IN VARCHAR2
) AS
BEGIN
    DELETE FROM Soils WHERE type = p_type;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20032, 'Soil type "' || p_type || '" does not exist.');
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -2292 THEN
            RAISE_APPLICATION_ERROR(-20033, 'Cannot delete soil - there are plants using this soil.');
        ELSE
            RAISE;
        END IF;
END delete_soil;
/

-- ============================================
-- ROOMS
-- ============================================

-- Dodanie nowego pokoju
CREATE OR REPLACE PROCEDURE add_room(
    p_name IN VARCHAR2,
    p_sunlight_level IN VARCHAR2,
    p_typical_humidity IN VARCHAR2
) AS
BEGIN
    INSERT INTO Rooms (name, sunlight_level, typical_humidity)
    VALUES (p_name, p_sunlight_level, p_typical_humidity);
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20042, 'Room with name "' || p_name || '" already exists.');
END add_room;
/

-- Aktualizacja pokoju
CREATE OR REPLACE PROCEDURE update_room(
    p_name IN VARCHAR2,
    p_sunlight_level IN VARCHAR2,
    p_typical_humidity IN VARCHAR2
) AS
BEGIN
    UPDATE Rooms 
    SET sunlight_level = p_sunlight_level, typical_humidity = p_typical_humidity
    WHERE name = p_name;
    
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20043, 'Room "' || p_name || '" does not exist.');
    END IF;
END update_room;
/

-- Usunięcie pokoju
CREATE OR REPLACE PROCEDURE delete_room(
    p_name IN VARCHAR2
) AS
BEGIN
    DELETE FROM Rooms WHERE name = p_name;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20043, 'Room "' || p_name || '" does not exist.');
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -2292 THEN
            RAISE_APPLICATION_ERROR(-20044, 'Cannot delete room - there are plants in this room.');
        ELSE
            RAISE;
        END IF;
END delete_room;
/

-- ============================================
-- POTS
-- ============================================

-- Dodanie nowej doniczki
CREATE OR REPLACE PROCEDURE add_pot(
    p_material IN VARCHAR2,
    p_diameter IN NUMBER,
    p_color IN VARCHAR2 DEFAULT NULL,
    p_pot_id OUT NUMBER
) AS
BEGIN
    IF p_diameter <= 0 THEN
        RAISE_APPLICATION_ERROR(-20050, 'Pot diameter must be greater than zero.');
    END IF;

    INSERT INTO Pots (material, diameter, color)
    VALUES (p_material, p_diameter, p_color)
    RETURNING pot_id INTO p_pot_id;
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20051, 'Pot made of "' || p_material || '" with diameter ' || p_diameter || 'cm already exists.');
END add_pot;
/

-- Aktualizacja doniczki
CREATE OR REPLACE PROCEDURE update_pot(
    p_pot_id IN NUMBER,
    p_material IN VARCHAR2,
    p_diameter IN NUMBER,
    p_color IN VARCHAR2
) AS
BEGIN
    IF p_diameter <= 0 THEN
        RAISE_APPLICATION_ERROR(-20050, 'Pot diameter must be greater than zero.');
    END IF;

    UPDATE Pots 
    SET material = p_material, diameter = p_diameter, color = p_color
    WHERE pot_id = p_pot_id;
    
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20052, 'Pot with ID ' || p_pot_id || ' does not exist.');
    END IF;
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20051, 'Pot made of "' || p_material || '" with diameter ' || p_diameter || 'cm already exists.');
END update_pot;
/

-- Usunięcie doniczki
CREATE OR REPLACE PROCEDURE delete_pot(
    p_pot_id IN NUMBER
) AS
BEGIN
    DELETE FROM Pots WHERE pot_id = p_pot_id;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20052, 'Pot with ID ' || p_pot_id || ' does not exist.');
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -2292 THEN
            RAISE_APPLICATION_ERROR(-20053, 'Cannot delete pot - there are plants in this pot.');
        ELSE
            RAISE;
        END IF;
END delete_pot;
/

-- ============================================
-- AUTOMATYZACJA (SCHEDULER)
-- ============================================

-- Procedura do uruchamiania codziennie przez scheduler
CREATE OR REPLACE PROCEDURE daily_maintenance AS
BEGIN
    -- Aktualizacja przeterminowanych zadań
    UPDATE Tasks 
    SET status = 'Missed' 
    WHERE status = 'Pending' AND planned_date < CURRENT_TIMESTAMP;
    
    -- Generowanie powiadomień na 24h do przodu
    generate_notifications(24);
END daily_maintenance;
/

-- ============================================
-- HARMONOGRAM ZADAŃ (SCHEDULER)
-- ============================================
BEGIN
    BEGIN
        DBMS_SCHEDULER.DROP_JOB(job_name => 'JOB_DAILY_PLANT_MAINTENANCE');
    EXCEPTION
        WHEN OTHERS THEN NULL;
    END;

    DBMS_SCHEDULER.CREATE_JOB (
        job_name        => 'JOB_DAILY_PLANT_MAINTENANCE',
        job_type        => 'PLSQL_BLOCK',
        job_action      => 'BEGIN daily_maintenance; END;',
        start_date      => SYSTIMESTAMP,
        repeat_interval => 'FREQ=DAILY; BYHOUR=6; BYMINUTE=0; BYSECOND=0',
        enabled         => TRUE,
        comments        => 'Codzienna aktualizacja statusów zadań i generowanie powiadomień'
    );
END;
/