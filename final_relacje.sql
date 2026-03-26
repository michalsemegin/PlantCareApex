create table Species (
    name varchar2(100),
    light_requirements varchar2(20) check (light_requirements in ('Low', 'Medium', 'High')),
    water_requirements varchar2(20) check (water_requirements in ('Low', 'Medium', 'High')),
    difficulty varchar2(20) check (difficulty in ('Easy', 'Intermediate', 'Hard')),
    constraint PK_Species primary key (name)
);

create table Soils (
    type varchar2(50),
    drainage char(1) default 'Y' check (drainage in ('Y', 'N')),
    description varchar2(255),
    constraint PK_Soil primary key (type)
);

create table Rooms (
    name varchar2(100),
    sunlight_level varchar2(20) check (sunlight_level in ('Low', 'Medium', 'High')),
    typical_humidity varchar2(20) check (typical_humidity in ('Low', 'Medium', 'High')),
    constraint PK_Room primary key (name)
);

create table Pots (
    pot_id number generated always as identity,
    material varchar2(50) not null,
    diameter number(5,2) not null,
    color varchar2(50),
    constraint PK_Pot primary key (pot_id),
    constraint UQ_Pot_Material_Diameter unique (material, diameter)
);

create table App_users (
    email varchar2(100) not null,
    password_hash varchar2(200) not null,
    first_name varchar2(100) not null,
    last_name varchar2(100) not null,
    created_at timestamp default current_timestamp not null,
    constraint PK_App_user primary key (email)
);

create table Plants (
    plant_id number generated always as identity,
    nickname varchar2(100) not null,
    height_cm number(10,2),
    status varchar2(50) not null check (status in ('Healthy', 'Needs Attention', 'Sick', 'Dead')),
    added_at timestamp default current_timestamp not null,

    user_email varchar2(100),
    species_name varchar2(100) not null,
    room_name varchar2(100) not null,
    soil_type varchar2(50),
    pot_id number,

    constraint PK_Plant primary key (plant_id),
    constraint UQ_Plant_User_Nickname unique (user_email, nickname),

    constraint FK_Plant_User foreign key (user_email) references App_users(email) on delete cascade,

    constraint FK_Plant_Species foreign key (species_name) references Species(name),
    constraint FK_Plant_Room foreign key (room_name) references Rooms(name),
    constraint FK_Plant_Soil foreign key (soil_type) references Soils(type),
    constraint FK_Plant_Pot foreign key (pot_id) references Pots(pot_id)
);

create table Care_histories (
    care_history_id number generated always as identity,
    task_type varchar2(20) not null check (task_type in ('Watering', 'Fertilizing', 'Pruning', 'Repotting', 'Pest Control')),
    performed_at timestamp default current_timestamp not null,
    plant_id number not null,

    constraint PK_Care_History primary key (care_history_id),
    constraint UQ_Care_History unique (plant_id, task_type, performed_at),
    constraint FK_Care_History_Plant foreign key (plant_id) references Plants(plant_id) on delete cascade
);

create table Tasks (
    task_id number generated always as identity,
    task_type varchar2(20) check (task_type in ('Watering', 'Fertilizing', 'Pruning', 'Repotting', 'Pest Control')),
    planned_date timestamp not null,
    status varchar2(20) not null check (status in ('Pending', 'Completed', 'Missed')),
    notes varchar2(255),
    plant_id number not null,

    constraint PK_Task primary key (task_id),
    constraint UQ_Task unique (plant_id, planned_date, task_type),
    constraint FK_Task_Plant foreign key (plant_id) references Plants(plant_id) on delete cascade
);

create table Notifications (
    notification_id number generated always as identity,
    sent_at timestamp default current_timestamp not null,
    read_status char(1) default 'N' check (read_status in ('Y', 'N')) not null,
    message varchar2(255),
    task_id number not null,

    constraint PK_Notification primary key (notification_id),
    constraint UQ_Notification unique (task_id, sent_at),
    constraint FK_Notification_Task foreign key (task_id) references Tasks(task_id) on delete cascade
);