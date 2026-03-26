-- 1. GATUNKI
INSERT INTO Species (name, light_requirements, water_requirements, difficulty) 
VALUES ('Monstera Deliciosa', 'Medium', 'Medium', 'Easy');

INSERT INTO Species (name, light_requirements, water_requirements, difficulty) 
VALUES ('Sansevieria (Wężownica)', 'Low', 'Low', 'Easy');

INSERT INTO Species (name, light_requirements, water_requirements, difficulty) 
VALUES ('Calathea Orbifolia', 'Low', 'High', 'Hard');

INSERT INTO Species (name, light_requirements, water_requirements, difficulty) 
VALUES ('Ficus Lyrata', 'High', 'Medium', 'Intermediate');

-- 2. GLEBY
INSERT INTO Soils (type, drainage, description) 
VALUES ('Uniwersalna', 'Y', 'Standardowa mieszanka torfowa');

INSERT INTO Soils (type, drainage, description) 
VALUES ('Dla sukulentów', 'Y', 'Mieszanka z dużą ilością piasku i perlitu');

INSERT INTO Soils (type, drainage, description) 
VALUES ('Bigos (Aroid Mix)', 'Y', 'Chipsy kokosowe, kora, perlit - bardzo przepuszczalna');

-- 3. POKOJE
INSERT INTO Rooms (name, sunlight_level, typical_humidity) 
VALUES ('Salon', 'High', 'Medium');

INSERT INTO Rooms (name, sunlight_level, typical_humidity) 
VALUES ('Łazienka', 'Low', 'High');

INSERT INTO Rooms (name, sunlight_level, typical_humidity) 
VALUES ('Sypialnia', 'Medium', 'Medium');

-- 4. DONICZKI
INSERT INTO Pots (material, diameter, color) VALUES ('Ceramiczna', 12.00, 'Biały');
INSERT INTO Pots (material, diameter, color) VALUES ('Plastikowa', 15.00, 'Terakota');
INSERT INTO Pots (material, diameter, color) VALUES ('Betonowa', 22.00, 'Szary');
INSERT INTO Pots (material, diameter, color) VALUES ('Gliana', 10.00, 'Ceglasty');

-- 5. UŻYTKOWNIK
INSERT INTO App_users (email, password_hash, first_name, last_name) 
VALUES ('student@uni.edu.pl', 'Student123', 'Jan', 'Kowalski');

-- 6. ROŚLINY
INSERT INTO Plants (nickname, height_cm, status, user_email, species_name, room_name, soil_type, pot_id) 
VALUES ('Moja Monstera', 65.5, 'Healthy', 'student@uni.edu.pl', 'Monstera Deliciosa', 'Salon', 'Bigos (Aroid Mix)', 1);

INSERT INTO Plants (nickname, height_cm, status, user_email, species_name, room_name, soil_type, pot_id) 
VALUES ('Żelazna Dama', 25.0, 'Needs Attention', 'student@uni.edu.pl', 'Sansevieria (Wężownica)', 'Sypialnia', 'Dla sukulentów', 3);

INSERT INTO Plants (nickname, height_cm, status, user_email, species_name, room_name, soil_type, pot_id) 
VALUES ('Kapryśna Kalatea', 15.0, 'Sick', 'student@uni.edu.pl', 'Calathea Orbifolia', 'Łazienka', 'Uniwersalna', 2);

-- 7. HISTORIA PIELĘGNACJI
INSERT INTO Care_histories (task_type, performed_at, plant_id)
VALUES ('Watering', SYSTIMESTAMP - 7, (SELECT plant_id FROM Plants WHERE nickname = 'Moja Monstera'));

INSERT INTO Care_histories (task_type, performed_at, plant_id)
VALUES ('Fertilizing', SYSTIMESTAMP - 14, (SELECT plant_id FROM Plants WHERE nickname = 'Moja Monstera'));

INSERT INTO Care_histories (task_type, performed_at, plant_id)
VALUES ('Repotting', SYSTIMESTAMP - 30, (SELECT plant_id FROM Plants WHERE nickname = 'Żelazna Dama'));

-- 8. ZADANIA
INSERT INTO Tasks (task_type, planned_date, status, notes, plant_id)
VALUES ('Watering', SYSTIMESTAMP - 2, 'Pending', 'Zapomniałem podlać!', (SELECT plant_id FROM Plants WHERE nickname = 'Kapryśna Kalatea'));

INSERT INTO Tasks (task_type, planned_date, status, notes, plant_id)
VALUES ('Pruning', SYSTIMESTAMP + 1/24, 'Pending', 'Przyciąć suchy liść', (SELECT plant_id FROM Plants WHERE nickname = 'Moja Monstera'));

INSERT INTO Tasks (task_type, planned_date, status, notes, plant_id)
VALUES ('Fertilizing', SYSTIMESTAMP + 7, 'Pending', 'Nawóz wiosenny', (SELECT plant_id FROM Plants WHERE nickname = 'Żelazna Dama'));

-- 9. POWIADOMIENIA
INSERT INTO Notifications (sent_at, read_status, message, task_id)
VALUES (SYSTIMESTAMP - 2, 'N', 'Pamiętaj o podlaniu Calathea!', 
       (SELECT task_id FROM Tasks WHERE notes = 'Zapomniałem podlać!'));

COMMIT;