workspace "VAMS" "Модель C4 системи управління архівом, оцінкою та реалізацією вінтажного одягу (ЛР № 8)" {

    !impliedRelationships false

    model {

        // Особи - актори ЛР № 6
        client = person "Клієнт" "Переглядає паспорти речей, резервує й оплачує товар"
        admin = person "Адміністратор архіву" "Створює й публікує картки товарів, контролює резерви та продажі"
        expert = person "Експерт з автентифікації" "Вносить висновок legit check із фотодоказами"
        restorer = person "Реставратор" "Додає записи реставрації з фото «до/після»"

        // Зовнішні системи - другорядні актори ЛР № 6 (ES-01, ES-02, ES-03)
        auth = softwareSystem "Служба авторизації" "Google OAuth 2.0 / Apple ID: підтверджує особу користувача" "External"
        pay = softwareSystem "Платіжний шлюз" "Stripe / LiqPay: приймає оплату карткою й повертає результат" "External"
        deliv = softwareSystem "Служба доставки" "Нова Пошта: створює товарно-транспортні накладні (ТТН), веде статус доставки" "External"

        vams = softwareSystem "VAMS" "Облік унікальних вінтажних речей: паспорт речі, резервування й оплата, доставка" {

            web = container "Веб-застосунок" "Інтерфейс усіх ролей: каталог і паспорт речі, резервування з таймером, оплата, кабінет, панель адміністратора" "TypeScript, React (SPA)" "Browser"

            api = container "VAMS API" "Логіка прецедентів UC-01…UC-12: автентифікація, резервування, оплата, інтеграції із зовнішніми системами" "C#, ASP.NET Core" {

                group "Шар представлення" {
                    authFilter = component "Фільтр автентифікації й ролей" "Перевіряє токен доступу та роль; відхиляє запити без дійсного токена (UC-01, QR-03, CON-03)" "ASP.NET Core middleware, JWT"
                    accCtl = component "Контролер облікових записів" "Вхід за email і паролем та через Google / Apple ID (UC-01, UC-02)" "ASP.NET Core controller"
                    archCtl = component "Контролер архіву" "Картки товарів, публікація, паспорт, legit check, реставрація, панель адміністратора (UC-03…UC-07, UC-12)" "ASP.NET Core controller"
                    resCtl = component "Контролер резервування" "Приймає вибір товару, повертає стан і таймер резерву (UC-08)" "ASP.NET Core controller"
                    payCtl = component "Контролер оплати й замовлень" "Приймає запити оплати та перегляду замовлень (UC-09, UC-11)" "ASP.NET Core controller"
                }

                group "Шар застосунку й домену" {
                    accSvc = component "Керування обліковими записами" "Автентифікація, видача токенів доступу, прив’язка Google / Apple ID (UC-01, UC-02)" "C#, сервісний клас"
                    catSvc = component "Керування каталогом" "Картка товару, динамічні заміри за категорією, публікація, паспорт, статистика (UC-03, UC-06, UC-07, UC-12)" "C#, сервісний клас"
                    expSvc = component "Керування експертизою й реставрацією" "Висновок legit check і записи реставрації; зміни лише для ролей «експерт» і «реставратор» (UC-04, UC-05, QR-03)" "C#, сервісний клас"
                    resMgr = component "Керування резервуванням" "Перевіряє доступність і створює резерв на 15 хв в одній транзакції (UC-08, FR-07)" "C#, сервісний клас"
                    payMgr = component "Керування оплатою" "Створює замовлення й платіжну сесію, перевіряє результат, фіксує продаж (UC-09, FR-09)" "C#, сервісний клас"
                    delMgr = component "Керування доставкою" "Створює накладну ТТН після оплати, показує статус доставки (UC-10, UC-11, FR-10)" "C#, сервісний клас"
                }

                group "Шар інфраструктури" {
                    repos = component "Репозиторії MySQL" "Реалізують ІРепозиторійТоварів, ІРепозиторійЗамовлень, ІРепозиторійКористувачів, ІРепозиторійКатегорій (Repository)" "Entity Framework Core"
                    payAdapter = component "Адаптер платіжного шлюзу" "Реалізує ІПлатіжнийШлюз: створює сесію, ініціює оплату, запитує результат (Adapter)" "C#, HttpClient"
                    delAdapter = component "Адаптер служби доставки" "Реалізує ІСлужбаДоставки: створює ТТН і запитує статус (Adapter)" "C#, HttpClient"
                    fileAdapter = component "Адаптер сховища фотографій" "Реалізує ІСховищеФайлів: зберігає фото й повертає посилання (Adapter)" "C#, S3 SDK"
                }

            }

            db = container "База даних vams" "11 таблиць ЛР № 4: користувачі, товари, заміри, перевірки, реставрації, резерви, замовлення, платежі, відправлення" "MySQL 8.0 (InnoDB)" "Database"

            files = container "Сховище фотографій" "Фото бирок і реставрації; у БД зберігаються лише посилання на файли" "MinIO (S3-сумісне сховище)" "Storage"

            sched = container "Планувальник резервів" "Щохвилини знімає прострочені резерви й повертає товар у каталог (FR-08)" "C#, .NET Worker Service"

        }

        // Рівень 1 - системний контекст (без технологій)
        client -> vams "Переглядає паспорти речей, резервує й оплачує товар"
        admin -> vams "Створює й публікує картки, контролює резерви й продажі"
        expert -> vams "Вносить висновок legit check із фотодоказами"
        restorer -> vams "Додає записи реставрації з фото «до/після»"
        vams -> auth "Перевіряє особу при вході через Google / Apple ID"
        vams -> pay "Створює платіжні сесії й отримує результат оплати"
        vams -> deliv "Замовляє накладні ТТН і дізнається статус доставки"

        // Рівень 2 - контейнери (з протоколами)
        client -> web "Переглядає паспорти, резервує й оплачує товар" "HTTPS"
        admin -> web "Створює картки, публікує їх, дивиться панель" "HTTPS"
        expert -> web "Вносить висновок legit check" "HTTPS"
        restorer -> web "Додає записи реставрації" "HTTPS"
        web -> auth "Перенаправляє на вхід через Google / Apple ID" "OAuth 2.0 / HTTPS"
        web -> pay "Передає реквізити картки у форму шлюзу, отримує токен" "HTTPS"
        web -> files "Завантажує фото товарів за посиланнями" "HTTPS"
        web -> api "Викликає API з токеном доступу" "JSON/HTTPS"
        api -> auth "Перевіряє ID-токен Google / Apple ID" "OIDC/HTTPS"
        api -> pay "Створює сесію, ініціює оплату, запитує результат" "JSON/HTTPS"
        api -> deliv "Створює ТТН, запитує статус доставки" "JSON/HTTPS"
        api -> db "Читає й записує дані в транзакціях" "SQL/TCP"
        api -> files "Зберігає фото, отримує посилання" "S3 API/HTTP"
        sched -> db "Знаходить прострочені резерви й знімає блокування" "SQL/TCP"

        // Рівень 3 - компоненти VAMS API
        web -> authFilter "Надсилає запити з токеном доступу" "JSON/HTTPS"
        authFilter -> accCtl "Передає запит"
        authFilter -> archCtl "Передає запит ролей «адміністратор», «експерт», «реставратор»"
        authFilter -> resCtl "Передає запит клієнта"
        authFilter -> payCtl "Передає запит клієнта"
        accCtl -> accSvc "Викликає"
        archCtl -> catSvc "Викликає"
        archCtl -> expSvc "Викликає"
        resCtl -> resMgr "Викликає"
        payCtl -> payMgr "Викликає"
        payCtl -> delMgr "Запитує замовлення й статус доставки"
        payMgr -> delMgr "Запитує створення накладної (include UC-10)"
        accSvc -> repos "Читає й зберігає користувачів"
        catSvc -> repos "Читає й зберігає каталог"
        expSvc -> repos "Зберігає висновки й записи"
        resMgr -> repos "Знаходить і зберігає товар із резервами"
        payMgr -> repos "Знаходить і зберігає замовлення, товар"
        delMgr -> repos "Зберігає відправлення"
        accSvc -> auth "Перевіряє ID-токен" "OIDC/HTTPS"
        payMgr -> payAdapter "Створює сесію, ініціює оплату, запитує результат"
        delMgr -> delAdapter "Створює ТТН"
        catSvc -> fileAdapter "Зберігає фото товару"
        expSvc -> fileAdapter "Зберігає фото бирок і «до/після»"
        repos -> db "Читає й записує дані" "SQL/TCP"
        payAdapter -> pay "Викликає API шлюзу" "JSON/HTTPS"
        delAdapter -> deliv "Викликає API служби доставки" "JSON/HTTPS"
        fileAdapter -> files "Записує файли" "S3 API/HTTP"

        // Розгортання
        prod = deploymentEnvironment "Production" {

            deploymentNode "Пристрій користувача" "" "ПК або смартфон, веб-браузер" {
                webInst = containerInstance web
            }

            deploymentNode "Сервер застосунків" "" "Ubuntu Server 24.04 LTS, Docker Engine" {
                proxy = infrastructureNode "Зворотний проксі" "Завершує TLS, роздає статичні файли SPA, маршрутизує /api і /media" "nginx"
                apiInst = containerInstance api
                schedInst = containerInstance sched
                filesInst = containerInstance files
            }

            deploymentNode "Сервер бази даних" "" "Ubuntu Server 24.04 LTS" {
                deploymentNode "СКБД" "" "MySQL 8.0 Community Server" {
                    dbInst = containerInstance db
                }
            }

        }

        webInst -> proxy "Завантажує SPA, надсилає запити до API, отримує фото" "HTTPS, порт 443"
        proxy -> apiInst "Передає запити до API" "HTTP, порт 5000"
        proxy -> filesInst "Віддає фото за посиланнями" "HTTP, порт 9000"

    }

    views {

        systemContext vams "Context" "Діаграма системного контексту VAMS" {
            include *
            autoLayout lr
        }

        container vams "Containers" "Діаграма контейнерів VAMS" {
            include *
            autoLayout tb
        }

        component api "Components" "Діаграма компонентів контейнера VAMS API" {
            include *
            // зв’язки показано на діаграмі контейнерів
            exclude relationship==web->auth
            exclude relationship==web->pay
            exclude relationship==web->files
            autoLayout tb
        }

        dynamic vams "UC09" "Динамічна діаграма UC-09 «Оплатити замовлення»" {
            client -> web "Переходить до оплати й вводить адресу доставки"
            web -> api "Надсилає запит розпочати оплату резерву"
            api -> db "Знаходить товар за резервом, перевіряє, що резерв активний"
            api -> pay "Створює платіжну сесію для замовлення"
            api -> db "Зберігає замовлення «очікує оплати» й платіж із номером сесії"
            web -> pay "Передає реквізити картки у форму шлюзу й отримує токен"
            web -> api "Надсилає токен картки для оплати"
            api -> pay "Ініціює оплату за токеном"
            api -> pay "Запитує результат оплати (до 10 с)"
            api -> db "Фіксує продаж в одній транзакції: товар «продано», резерв «оплачений», замовлення «оплачено», платіж «успішно»"
            api -> deliv "Створює накладну ТТН (UC-10, include)"
            api -> db "Зберігає відправлення з номером ТТН"
            autoLayout lr
        }

        deployment vams prod "Deployment" "Діаграма розгортання, середовище Production" {
            include *
            // запити від браузера проходять через зворотний проксі
            exclude relationship==webInst->apiInst
            exclude relationship==webInst->filesInst
            autoLayout lr
        }

        styles {

            element "Element" {
                color #ffffff
            }

            element "Person" {
                shape Person
                background #08427b
            }

            element "Software System" {
                background #1168bd
            }

            element "External" {
                background #999999
            }

            element "Container" {
                background #438dd5
            }

            element "Browser" {
                shape WebBrowser
            }

            element "Database" {
                shape Cylinder
            }

            element "Storage" {
                shape Folder
            }

            element "Component" {
                background #85bbf0
                color #000000
            }

            element "Infrastructure Node" {
                background #e5e5e5
                color #000000
            }

        }

    }

}
