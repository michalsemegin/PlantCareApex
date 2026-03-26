CREATE OR REPLACE FORCE VIEW V_MY_PLANTS AS
SELECT 
    p.plant_id, 
    p.nickname, 
    p.height_cm, 
    p.status, 
    p.added_at,
    p.user_email,
    p.species_name, 
    p.room_name, 
    p.soil_type,
    p.pot_id,
    pt.material || ' ' || pt.diameter || 'cm' AS pot_display,
    s.light_requirements, 
    s.water_requirements,
    CASE status 
        WHEN 'Healthy' THEN 'fa-smile-o'
        WHEN 'Needs Attention' THEN 'fa-exclamation-circle'
        WHEN 'Sick' THEN 'fa-medkit'
        WHEN 'Dead' THEN 'fa-ban'
    END as status_icon
FROM Plants p
LEFT JOIN Species s ON p.species_name = s.name
LEFT JOIN Pots pt ON p.pot_id = pt.pot_id;

CREATE OR REPLACE FORCE VIEW V_MY_TASKS AS
SELECT 
    t.task_id, 
    t.task_type, 
    t.planned_date, 
    t.status, 
    t.notes,
    p.plant_id,
    p.nickname AS plant_name,
    p.user_email,
    CASE
        WHEN t.status = 'Missed' THEN 'Y' 
        WHEN t.planned_date < SYSTIMESTAMP AND t.status = 'Pending' THEN 'Y' ELSE 'N' 
    END as is_overdue
FROM Tasks t
JOIN Plants p ON t.plant_id = p.plant_id;