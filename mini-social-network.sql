create database mini_social_network;
use mini_social_network;

create table users (
    user_id int auto_increment primary key,
    username varchar(50) not null unique,
    password varchar(255) not null,
    email varchar(100) not null unique,
    created_at datetime default current_timestamp
);

create table posts (
    post_id int auto_increment primary key,
    user_id int not null,
    content text not null,
    created_at datetime default current_timestamp,
    constraint fk_posts_user
        foreign key (user_id)
        references users(user_id)
        on delete cascade
);

create table comments (
    comment_id int auto_increment primary key,
    post_id int not null,
    user_id int not null,
    content text not null,
    created_at datetime default current_timestamp,
    constraint fk_comments_post
        foreign key (post_id)
        references posts(post_id)
        on delete cascade,
    constraint fk_comments_user
        foreign key (user_id)
        references users(user_id)
        on delete cascade
);

create table likes (
    user_id int not null,
    post_id int not null,
    created_at datetime default current_timestamp,
    primary key (user_id, post_id),
    constraint fk_likes_user
        foreign key (user_id)
        references users(user_id)
        on delete cascade,
    constraint fk_likes_post
        foreign key (post_id)
        references posts(post_id)
        on delete cascade
);

create table friends (
    user_id int not null,
    friend_id int not null,
    status varchar(20) default 'pending',
    created_at datetime default current_timestamp,
    primary key (user_id, friend_id),
    constraint fk_friends_user
        foreign key (user_id)
        references users(user_id)
        on delete cascade,
    constraint fk_friends_friend
        foreign key (friend_id)
        references users(user_id)
        on delete cascade,
    constraint chk_friends_status
        check (status in ('pending', 'accepted'))
);

-- bai1
create table user_log (
    log_id int auto_increment primary key,
    user_id int,
    action varchar(100),
    log_time datetime default current_timestamp
);


delimiter $$
create procedure sp_register_user(
    in p_username varchar(50),
    in p_password varchar(255),
    in p_email varchar(100)
)
begin
    if exists (select 1 from users where username = p_username) then
        signal sqlstate '45000'
        set message_text = 'username da ton tai';
    end if;

    if exists (select 1 from users where email = p_email) then
        signal sqlstate '45000'
        set message_text = 'email da ton tai';
    end if;

    insert into users(username, password, email)
    values (p_username, p_password, p_email);
end$$
delimiter ;


delimiter $$
create trigger trg_user_register
after insert on users
for each row
begin
    insert into user_log(user_id, action)
    values (new.user_id, 'register');
end$$
delimiter ;


call sp_register_user('nam01','123','nam01@gmail.com');
call sp_register_user('nam02','123','nam02@gmail.com');
call sp_register_user('nam03','123','nam03@gmail.com');
select * from users;
select * from user_log;
-- lỗi
call sp_register_user('nam01','123','test@gmail.com');


-- bai 2
create table post_log (
    log_id int auto_increment primary key,
    post_id int,
    action varchar(100),
    log_time datetime default current_timestamp
);


delimiter $$
create procedure sp_create_post(
    in p_user_id int,
    in p_content text
)
begin
    if p_content is null or trim(p_content) = '' then
        signal sqlstate '45000'
        set message_text = 'noi dung khong duoc rong';
    end if;

    insert into posts(user_id, content)
    values (p_user_id, p_content);
end$$
delimiter ;

delimiter $$

create trigger trg_post_insert
after insert on posts
for each row
begin
    insert into post_log(post_id, action)
    values (new.post_id, 'create post');
end$$
delimiter ;

-- bai3 
alter table posts
add like_count int default 0;

create table like_log (
    log_id int auto_increment primary key,
    user_id int,
    post_id int,
    action varchar(50),
    log_time datetime default current_timestamp
);

delimiter $$
create trigger trg_like_insert
after insert on likes
for each row
begin
    update posts
    set like_count = like_count + 1
    where post_id = new.post_id;

    insert into like_log(user_id, post_id, action)
    values (new.user_id, new.post_id, 'like');
end$$
delimiter ;

delimiter $$
create trigger trg_like_delete
after delete on likes
for each row
begin
    update posts
    set like_count = like_count - 1
    where post_id = old.post_id;

    insert into like_log(user_id, post_id, action)
    values (old.user_id, old.post_id, 'unlike');
end$$
delimiter ;

-- bai4 
delimiter $$
create procedure sp_send_friend_request(
    in p_sender int,
    in p_receiver int
)
begin
    if p_sender = p_receiver then
        signal sqlstate '45000'
        set message_text = 'khong the tu ket ban';
    end if;

    if exists (
        select 1 from friends
        where user_id = p_sender
        and friend_id = p_receiver
    ) then
        signal sqlstate '45000'
        set message_text = 'da gui loi moi truoc do';
    end if;

    insert into friends(user_id, friend_id, status)
    values (p_sender, p_receiver, 'pending');
end$$
delimiter ;

-- bai5
delimiter $$
create trigger trg_accept_friend
after update on friends
for each row
begin
    if old.status = 'pending' and new.status = 'accepted' then
        insert ignore into friends(user_id, friend_id, status)
        values (new.friend_id, new.user_id, 'accepted');
    end if;
end$$
delimiter ;

-- bai6
delimiter $$
create procedure sp_remove_friend(
    in p_user1 int,
    in p_user2 int
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
    end;

    start transaction;

    delete from friends
    where (user_id = p_user1 and friend_id = p_user2)
       or (user_id = p_user2 and friend_id = p_user1);

    commit;
end$$
delimiter ;

-- bai7
delimiter $$
create procedure sp_delete_post(
    in p_post_id int,
    in p_user_id int
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
    end;

    if not exists (
        select 1 from posts
        where post_id = p_post_id
        and user_id = p_user_id
    ) then
        signal sqlstate '45000'
        set message_text = 'khong co quyen xoa bai';
    end if;

    start transaction;

    delete from posts where post_id = p_post_id;

    commit;
end$$
delimiter ;

-- bai8
delimiter $$
create procedure sp_delete_user(
    in p_user_id int
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
    end;

    start transaction;

    delete from users where user_id = p_user_id;

    commit;
end$$













