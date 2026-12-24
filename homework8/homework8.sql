-- Задание 1
-- Оптимизация отчёта по автору и тегу:
-- Возьмите запрос: «найти 10 самых популярных опубликованных постов конкретного автора (author_id = 1)
-- за последние 30 дней».
-- Снимите EXPLAIN (ANALYZE, BUFFERS) до индекса.
-- Спроектируйте оптимальный составной (или частичный составной) индекс, объясните в комментарии
-- выбор порядка колонок, создайте индекс и снимите EXPLAIN (ANALYZE, BUFFERS)
-- после (приложите сравнение Execution Time и Buffers).

select a.id, a.username, p.title
from posts p
left join authors a on a.id = p.author_id;
-- нужен автор 3

explain (analyze, buffers)
select id, title, views, created_at
from posts p 
where author_id = 3 and published = true and created_at >= now() - interval '30 days'
order by views desc
limit 10;

-- До индекса: Buffers: shared hit=112 read=5727, Execution Time: 90.369 ms

create index idx_posts_author on posts (author_id, created_at, views desc) include (id, title) where published = true;

analyze posts;

-- После индекса: Buffers: shared hit=5 read=452, Execution Time: 16.370 ms

-- Задание 2
-- Сравнение GIN + pg_trgm vs B-tree на большой таблице (100 000+ строк):
-- На наших 100 000+ строках posts сравните план и время выполнения
-- SELECT id, title FROM posts WHERE title ILIKE '%42500%'; с триграммным GIN-индексом 
-- (idx_posts_title_trgm) и без него 
-- временно удалив индекс внутри BEGIN; DROP INDEX ...; EXPLAIN ANALYZE ...; ROLLBACK; — 
-- безопасный способ без потери индекса!). Зафиксируйте разницу в миллисекундах в комментарии.

select count(*) from posts;

-- Создаем обычный индекс
create index idx_posts_title_btree on posts using btree (title);

explain (analyze, buffers)
select id, title 
from posts
where title ilike '%42500%';

-- Execution Time: 83.650 ms

-- Создаём триграммный GIN-индекс
create extension if not exists pg_trgm;

create index idx_posts_title_trgm on posts using gin (title gin_trgm_ops);

analyze posts;

-- Execution Time: 0.425 ms - с тригранным индексом

begin;

drop index idx_posts_title_trgm;

explain (analyze, buffers)
select id, title 
from posts
where title ilike '%42500%';

rollback;

-- Задание 3
-- Конкурентная очередь задач (SELECT ... FOR UPDATE SKIP LOCKED):
-- Изучите модификатор SKIP LOCKED (и NOWAIT) для SELECT ... FOR UPDATE.
-- Создайте тестовую таблицу очереди email_jobs(id SERIAL PRIMARY KEY, payload TEXT, status VARCHAR(20) DEFAULT 'pending') с 5 записями.
-- В двух параллельных окнах psql откройте транзакции:
-- Окно 1: BEGIN; SELECT * FROM email_jobs WHERE status = 'pending' ORDER BY id LIMIT 1 FOR UPDATE SKIP LOCKED; → забирает задачу id = 1.
-- Окно 2 (не дожидаясь коммита Окна 1!): выполните ту же команду — убедитесь, что Окно 2 не зависло, а мгновенно взяло задачу id = 2!
-- Запишите сценарий и объяснение в homework8.sql, почему именно на SKIP LOCKED строят фоновые очереди задач в PostgreSQL.


begin;

create table email_jobs_new (
	id serial primary key,
	payload text,
	status varchar(20) default 'pending'
);

insert into email_jobs_new (payload) values 
('Отправить письмо получателю 1'),
('Отправить письмо получателю 2'),
('Отправить письмо получателю 3'),
('Отправить письмо получателю 4'),
('Отправить письмо получателю 5');

commit;

select * from email_jobs_new order by id;

select pg_backend_pid();

begin;

select *
from public.email_jobs_new
where status = 'pending'
order  BY id
limit 1
for update skip locked;

-- Окно 1 пропускает заблокированную строку id = 1
-- и блокирует следующую доступную запись id = 2.
-- Запрос не ждёт освобождения блокировки строки из окна 1.
-- Конкретное время исполнения зависит от окружения.
--
-- Фактический результат окна 1: id = 2
-- Фактический результат окна 2: id = 1

commit;

begin;

select *
from public.email_jobs_new
where status = 'pending'
order  BY id
limit 1
for update;

-- FOR UPDATE             — ждёт освобождения занятой строки.
-- FOR UPDATE NOWAIT      — возвращает ошибку, не дожидаясь.
-- FOR UPDATE SKIP LOCKED — пропускает занятую строку и ищет следующую доступную запись.

-- Задание 4
-- **Исследование алгоритмов JOIN: Nested Loop vs Hash Join (* со звёздочкой):**
-- Выполните EXPLAIN ANALYZE для двух запросов к posts JOIN authors ON authors.id = posts.author_id:
-- А: с узким фильтром WHERE posts.id = 42 (1 строка);
-- Б: без фильтра по всей таблице 100 000+ строк.
-- Объясните в комментарии, почему в случае А планировщик выбрал Nested Loop, а в случае Б — Hash Join (или Merge Join).

analyze posts;
analyze authors;

explain (analyze, buffers)
select p.id as post_id, p.title as post_title, a.id as author_id, a.username as name
from posts p
join authors a on a.id = p.author_id
where p.id = 42;
-- Когда выбираем 1 пост: Nested Loop  (cost=0.42..9.57 rows=1 width=55) (actual time=3.506..3.539 rows=1 loops=1)

-- Планировщик может выбрать Nested Loop, поскольку условие WHERE p.id = 42 позволяет получить максимум одну запись
-- с помощью индекса posts_pkey. Для найденного поста PostgreSQL выполняет поиск соответствующего автора по его
-- первичному ключу. При таком небольшом количестве записей нет необходимости создавать хеш-таблицу или сортировать входные данные.

explain (analyze, buffers)
select p.id as post_id, p.title as post_title, a.id as author_id, a.username as name
from posts p
join authors a on a.id = p.author_id;
-- Когда все посты: Hash Join  (cost=1.14..10111.98 rows=300007 width=55) (actual time=1.912..288.501 rows=300007 loops=1)

-- При отсутствии условия WHERE необходимо обработать всю таблицу posts, содержащую более 100 000 записей.
-- Hash Join позволяет один раз построить хеш-таблицу по записям authors, используя id автора в качестве ключа.
-- Затем PostgreSQL сканирует таблицу posts и для каждой записи ищет соответствующего автора в хеш-таблице.
-- Такой подход может быть эффективнее многократного обращения к индексу authors.

-- Задание 5
-- **Итоговый мост к курсу Django (* со звёздочкой):**
-- Опишите в комментарии (как мини-шпаргалку перед модулем Django), как каждую из тем модуля PostgreSQL
-- вы будете применять в Django: типы данных, FK и ON DELETE → поля моделей и on_delete;
-- UniqueConstraint(condition=Q(...)) и Meta.indexes → частичные и составные индексы;
-- select_related / prefetch_related / only() / F() → борьба с N+1 и Lost Update;
-- transaction.atomic() + select_for_update() → целостность и блокировки.

/*
==========================================================
ПРИМЕНЕНИЕ ЗНАНИЙ POSTGRESQL В DJANGO
==========================================================

1. ТИПЫ ДАННЫХ И СВЯЗИ МЕЖДУ ТАБЛИЦАМИ

При разработке Django-приложений структуру базы данных
буду описывать с помощью моделей в файле models.py.

Соответствие типов данных PostgreSQL и Django:

INTEGER     -> models.IntegerField()
BIGINT      -> models.BigIntegerField()
VARCHAR     -> models.CharField(max_length=255)
TEXT        -> models.TextField()
BOOLEAN     -> models.BooleanField()
NUMERIC     -> models.DecimalField()
TIMESTAMPTZ -> models.DateTimeField()
JSONB       -> models.JSONField()
UUID        -> models.UUIDField()

Для создания внешних ключей (FOREIGN KEY)
буду использовать models.ForeignKey().

Например:

Для управления удалением связанных объектов:

CASCADE  — удаление связанных объектов;
PROTECT  — запрет удаления;
RESTRICT — ограничение удаления;
SET_NULL — установка NULL при удалении.

Для SET_NULL необходимо указать null=True.

Стандартные параметры on_delete реализуют поведение
удаления средствами Django и не равнозначны созданию
соответствующего SQL ON DELETE в PostgreSQL.

2. ОГРАНИЧЕНИЯ УНИКАЛЬНОСТИ И ИНДЕКСЫ

Для обеспечения уникальности данных буду использовать
UniqueConstraint в классе Meta модели.

Например, если необходимо разрешить только один
неопубликованный пост для каждого автора:

class Meta:
    constraints = [
        models.UniqueConstraint(
            fields=["author"],
            condition=Q(published=False),
            name="unique_author_draft"
        )
    ]

В PostgreSQL это соответствует частичному уникальному
индексу:

CREATE UNIQUE INDEX unique_author_draft
ON posts (author_id)
WHERE published = FALSE;

Для ускорения выборок буду использовать Meta.indexes.

Например:

class Meta:
    indexes = [
        models.Index(
            fields=["author", "created_at", "-views"],
            condition=Q(published=True),
            include=["id", "title"],
            name="post_author_date_views_idx"
        )
    ]

Индексы и ограничения будут создаваться посредством
миграций Django:

python manage.py makemigrations
python manage.py migrate


3. ОПТИМИЗАЦИЯ ЗАПРОСОВ И ПРОБЛЕМА N+1

Для уменьшения количества запросов к базе данных
буду использовать select_related и prefetch_related.

select_related() — для связей ForeignKey и OneToOneField.

Пример:

posts = Post.objects.select_related("author").all()

Django получает посты и их авторов одним SQL-запросом
с использованием JOIN.

prefetch_related() — для связей ManyToManyField
и обратных связей ForeignKey.

Пример:

posts = Post.objects.prefetch_related("tags").all()

Django выполняет отдельный запрос для связанных
объектов и объединяет результаты на уровне Python.

only() — для первоначальной загрузки только
необходимых полей модели.

Пример:

posts = Post.objects.only("id", "title")

При обращении к отложенному полю Django может выполнить
дополнительный запрос, поэтому only() необходимо
использовать осторожно.


4. ПРЕДОТВРАЩЕНИЕ LOST UPDATE

Для безопасного изменения счётчиков буду использовать
выражения F().

Например, увеличение количества просмотров поста:

Post.objects.filter(id=42).update(
    views=F("views") + 1
)

Аналогичный SQL-запрос:

UPDATE posts
SET views = views + 1
WHERE id = 42;

Вычисление происходит непосредственно в PostgreSQL,
что предотвращает потерю обновлений при одновременном
увеличении счётчика несколькими пользователями.


5. ТРАНЗАКЦИИ И БЛОКИРОВКИ

Для обеспечения целостности данных при выполнении
нескольких связанных операций буду использовать:

transaction.atomic()

Если операция завершится необработанной ошибкой,
изменения внутри транзакции будут отменены.

Для блокировки выбранных строк буду использовать:

select_for_update()

Пример:

with transaction.atomic():
    post = Post.objects.select_for_update().get(id=42)
    post.views += 1
    post.save(update_fields=["views"])

Строка будет заблокирована до завершения транзакции.

Для организации фоновых очередей задач можно применять:

select_for_update(skip_locked=True)

Например:

with transaction.atomic():
    job = (
        EmailJob.objects
        .select_for_update(skip_locked=True)
        .filter(status="pending")
        .order_by("id")
        .first()
    )

    if job is not None:
        job.status = "processing"
        job.save(update_fields=["status"])

Другие обработчики пропустят заблокированную задачу
и смогут получить следующую доступную запись.

Аналогично PostgreSQL NOWAIT можно использовать:

select_for_update(nowait=True)


==========================================================
*/


