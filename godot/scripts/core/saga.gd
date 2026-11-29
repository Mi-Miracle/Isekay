## Сюжет «Хронік Дивосвіту» і прохання містян.
## Основну лінію видає богиня Люмі розділами: розділ приходить, коли герой доріс до потрібного рівня
## і закрив попередній. Цілі рахуються подіями (note) або перевіряються наживо (рівень, загін, осколки).
## Володар Демонів Малдраґор реагує на кожен знайдений Осколок Печаті: шле Тінь, легіон, мисливців.
## Стан — Game.state.saga.
class_name Saga
extends RefCounted

static var pol_ref: Politics = null
static var hero_ref := Vector2.ZERO

const CHAPTERS := [
	{"id": "arrival", "lvl": 1, "title": "Розділ 1. Новенький у Дивосвіті", "lumi": ["Отже, ти тут! Ласкаво просимо в Дивосвіт! Я трохи переплутала координати, тож ти не в палаці, а… ну, десь.", "Перше завдання від богині: дійди до людей і навчися махати мечем. Без мене. Я дивитимусь. Дуже уважно."], "goals": [{"type": "town", "n": 2, "text": "Відвідай 2 поселення"}, {"type": "kills", "n": 8, "text": "Перемож 8 монстрів"}], "reward": {"gold": 150, "potions": 2, "xp": 80}, "done": "Ти вже не просто переродженець, а переродженець із досвідом! Я пишаюся. Майже не плачу."},
	{"id": "guild", "lvl": 3, "title": "Розділ 2. Папірці авантюриста", "lumi": ["Кожен поважний герой має реєстрацію в гільдії. Без неї тебе навіть до дракона не пустять. Бюрократія!", "Зайди в гільдію авантюристів у будь-якому місті й виконай пару доручень."], "goals": [{"type": "guild_reg", "n": 1, "text": "Зареєструйся в гільдії авантюристів"}, {"type": "guild", "n": 2, "text": "Здай 2 завдання гільдії"}], "reward": {"gold": 250, "xp": 150, "ethers": 1}, "done": "Ранговий значок тобі пасує! Чесно-чесно."},
	{"id": "dungeon", "lvl": 4, "title": "Розділ 3. Перше підземелля", "lumi": ["Під Дивосвітом повно підземель, а в кожному — бос, який дуже хоче з тобою познайомитися. Ногами.", "Зачисти одне підземелля до кінця. Бос — на останньому поверсі."], "goals": [{"type": "dungeon", "n": 1, "text": "Зачисти підземелля"}], "reward": {"gold": 400, "xp": 250, "potions": 2}, "done": "Ти пройшов(ла) підземелля! А я пройшла половину серіалу. Ми обоє молодці."},
	{"id": "neighbors", "lvl": 5, "title": "Розділ 4. Добрі сусіди", "lumi": ["Герой — це не тільки меч. Це ще й «допоможіть, у мене кіт на дереві».", "Візьми в таверні прохання містян і виконай два. Слава любить дрібниці."], "goals": [{"type": "side", "n": 2, "text": "Виконай 2 прохання містян (таверна)"}], "reward": {"gold": 300, "xp": 200}, "done": "Бабусі Дивосвіту тебе обожнюють. Це найсильніша фракція світу, повір."},
	{"id": "slimes", "lvl": 5, "title": "Розділ 5. Слизова лихоманка", "lumi": ["Слизи розплодились! Хтось лишив відро желе біля печери, і тепер… ну, ти розумієш.", "Прожени 10 слизів. Вони милі, але липкі."], "goals": [{"type": "kill_slime", "n": 10, "text": "Перемож 10 слизів"}], "reward": {"gold": 250, "xp": 220}, "done": "Слизи відступили. Деякі пообіцяли писати листи."},
	{"id": "roads", "lvl": 6, "title": "Розділ 6. Дорогами Дивосвіту", "lumi": ["Світ великий! А ти бачив(ла) тільки свій хутір. Мандруй!", "Відвідай 6 різних поселень. Бонус — якщо не загубишся."], "goals": [{"type": "town", "n": 6, "text": "Відвідай 6 поселень"}], "reward": {"gold": 350, "xp": 300}, "done": "Ти тепер справжній мандрівник! Мапа в тебе вже не біла, а з плямами від чаю."},
	{"id": "mount", "lvl": 6, "title": "Розділ 7. Чотири копита", "lumi": ["Пішки далеко не зайдеш. Ну, зайдеш, але повільно.", "Купи собі тварину в стайні: капібару, поні чи коня. Я раджу капібару. Капібара — це філософія."], "goals": [{"type": "mount", "n": 1, "text": "Придбай верхову тварину (Стайня)"}], "reward": {"gold": 200, "xp": 200}, "done": "Вітаю з транспортом! Не забувай годувати. І гладити."},
	{"id": "rank_e", "lvl": 7, "title": "Розділ 8. Ранг E", "lumi": ["Гільдія дивиться на тебе з повагою. Ну, з меншою зневагою.", "Підніми ранг гільдії до E. Більше завдань — більше очок."], "goals": [{"type": "rank", "n": 1, "text": "Досягни рангу гільдії E"}], "reward": {"gold": 400, "xp": 350}, "done": "Ранг E! «E» — це «Еге, який герой!»"},
	{"id": "seal", "lvl": 8, "title": "Розділ 9. Шепіт Печаті", "lumi": ["Слухай уважно, це вже серйозно. Тисячу років тому Володаря Демонів Малдраґора запечатали Печаттю.", "Печать тріснула. Три Осколки розлетілися по підземеллях Дивосвіту, і демони шукають їх.", "Я позначила ці підземелля 🔱 на мапі. Знайди перший Осколок! І будь обережний(а)."], "goals": [{"type": "shard", "n": 1, "text": "Здобудь перший Осколок Печаті 🔱"}], "reward": {"gold": 900, "xp": 600}, "done": "Перший Осколок у тебе! Він гуде. Не тримай біля вуха."},
	{"id": "shadow_wake", "lvl": 9, "title": "Розділ 10. Тінь прокинулась", "lumi": ["Малдраґор відчув Осколок. Тепер його тіні бродять по світу.", "Розбий 3 зграї монстрів на мапі — вони стали злішими."], "goals": [{"type": "roam", "n": 3, "text": "Розбий 3 мандрівні зграї на мапі"}], "reward": {"gold": 500, "xp": 450}, "done": "Зграї розбіглися. Тінь буркнула щось нецензурне. Я записала."},
	{"id": "bestiary", "lvl": 9, "title": "Розділ 11. Знай свого ворога", "lumi": ["Справжній герой знає, кого б'є. Хоча б по імені.", "Заповни 6 сторінок бестіарію (O)."], "goals": [{"type": "bestiary", "n": 6, "text": "Відкрий 6 сторінок бестіарію"}], "reward": {"gold": 400, "xp": 400}, "done": "Ти тепер вчений-монстрознавець! Окуляри видам пізніше."},
	{"id": "bosses", "lvl": 10, "title": "Розділ 12. Мисливець на босів", "lumi": ["Боси — це як звичайні монстри, тільки з пафосною музикою.", "Перемож 3 босів у підземеллях."], "goals": [{"type": "boss", "n": 3, "text": "Перемож 3 босів"}], "reward": {"gold": 700, "xp": 600, "potions": 3}, "done": "Три боси! Їхні мами вже пишуть скарги. Я їх ігнорую."},
	{"id": "home", "lvl": 10, "title": "Розділ 13. Власний куток", "lumi": ["Герой без дому — це як богиня без хмаринки. Сумно і мокро.", "Купи дім у «Маєтках» будь-якого містечка."], "goals": [{"type": "house", "n": 1, "text": "Купи дім (Маєтки)"}], "reward": {"gold": 500, "xp": 300}, "done": "Новосілля! Я принесу торт. З хмаринок. Він трохи полетить."},
	{"id": "garden", "lvl": 11, "title": "Розділ 14. Зелені руки", "lumi": ["Тепер — город! Трава, корінці, гарбузи. Здорове харчування героя.", "Збудуй прибудову до дому."], "goals": [{"type": "annex", "n": 1, "text": "Збудуй прибудову до дому"}], "reward": {"gold": 400, "xp": 350}, "done": "Прибудова! Ти вже майже поміщик(ця). Ще трохи — і податки."},
	{"id": "shard2", "lvl": 12, "title": "Розділ 15. Другий Осколок", "lumi": ["Другий Осколок кличе! Він у позначеному 🔱 підземеллі. Рівень там вищий — готуйся.", "Малдраґор шле тінь за тінню. Вперед!"], "goals": [{"type": "shard", "n": 2, "text": "Здобудь другий Осколок 🔱"}], "reward": {"gold": 1200, "xp": 900}, "done": "Два з трьох! Малдраґор гупає ногами так, що в Демонії землетрус."},
	{"id": "revenge", "lvl": 12, "title": "Розділ 16. Помста Володаря", "lumi": ["Ох. Малдраґор висадив Легіон Помсти просто біля тебе. Він дуже образливий.", "Перемож в армійських битвах двічі — на мапі підійди до ворожої армії й тисни E."], "goals": [{"type": "army_win", "n": 2, "text": "Виграй 2 битви з арміями"}], "reward": {"gold": 900, "xp": 800}, "done": "Легіон розбитий! Демони просять відпустку за власний рахунок."},
	{"id": "army", "lvl": 13, "title": "Розділ 17. Власна дружина", "lumi": ["Самому воювати з легіонами — це героїчно, але дурнувато.", "Найми 30 воїнів у казармі фортеці чи міста."], "goals": [{"type": "army", "n": 30, "text": "Найми військо з 30 воїнів"}], "reward": {"gold": 800, "xp": 600}, "done": "Твоя дружина салютує! Один випадково впустив спис. Буває."},
	{"id": "rank_d", "lvl": 14, "title": "Розділ 18. Ранг D", "lumi": ["Гільдія вже знає твоє ім'я! Іноді навіть правильно.", "Досягни рангу D."], "goals": [{"type": "rank", "n": 2, "text": "Досягни рангу гільдії D"}], "reward": {"gold": 900, "xp": 700}, "done": "Ранг D! «D» — це «Дуже Добре»!"},
	{"id": "friends", "lvl": 14, "title": "Розділ 19. Плече до плеча", "lumi": ["Самотність — ворог героя. Друзі — це ті, хто б'є монстрів поруч і краде твої пиріжки.", "Збери в загоні двох легенд-супутників (U)."], "goals": [{"type": "legend", "n": 2, "text": "Маєш 2 супутників у загоні"}], "reward": {"gold": 700, "xp": 600}, "done": "Тепер у тебе справжній загін! Як в аніме. Тільки з меншим бюджетом."},
	{"id": "artifact", "lvl": 15, "title": "Розділ 20. Реліквії давнини", "lumi": ["У Дивосвіті повно артефактів. Деякі навіть не прокляті!", "Знайди артефакт, зачистивши підземелля."], "goals": [{"type": "artifact", "n": 1, "text": "Знайди артефакт"}], "reward": {"gold": 800, "xp": 700}, "done": "Артефакт! Він світиться. Не облизуй."},
	{"id": "shard3", "lvl": 16, "title": "Розділ 21. Третій Осколок", "lumi": ["Останній Осколок. Найдальший і найнебезпечніший. Як мій кредит у бога торгівлі.", "Здобудь його — і Печать можна буде відновити."], "goals": [{"type": "shard", "n": 3, "text": "Здобудь третій Осколок 🔱"}], "reward": {"gold": 2000, "xp": 1500}, "done": "Усі три Осколки! Тепер Малдраґор не жартує. Він і раніше не жартував, але тепер — особливо."},
	{"id": "legion", "lvl": 17, "title": "Розділ 22. Чорний Легіон", "lumi": ["Малдраґор відправив свій Чорний Легіон прямо до тебе. З листівкою «помри».", "Розбий генерала Легіону в справжньому бою — підійди до червоної армії й тисни E."], "goals": [{"type": "legion", "n": 1, "text": "Розбий генерала Чорного Легіону"}], "reward": {"gold": 2500, "xp": 1500}, "done": "Легіон розбіг(ся)! Демони пишуть заяви. Але це не кінець."},
	{"id": "hunters", "lvl": 18, "title": "Розділ 23. Мисливці Темряви", "lumi": ["По твій слід ідуть Мисливці Темряви. Вони не втомлюються і не їдять. Жахливо нудні.", "Перемож 8 мандрівних зграй."], "goals": [{"type": "roam", "n": 8, "text": "Розбий 8 мандрівних зграй"}], "reward": {"gold": 1500, "xp": 1200}, "done": "Мисливців поменшало. Ті, що лишились, тепер ходять навшпиньках."},
	{"id": "imps", "lvl": 18, "title": "Розділ 24. Бісова робота", "lumi": ["Біси шпигують для Малдраґора. І крадуть шкарпетки. Мої!", "Перемож 15 бісів."], "goals": [{"type": "kill_imp", "n": 15, "text": "Перемож 15 бісів"}], "reward": {"gold": 1200, "xp": 1100}, "done": "Біси розбіглися. Шкарпетки повернулися. Не всі."},
	{"id": "land", "lvl": 19, "title": "Розділ 25. Свої землі", "lumi": ["Герой з землями — це вже не просто герой. Це майже лорд!", "Отримай свої землі в канцелярії при дворі."], "goals": [{"type": "land", "n": 1, "text": "Отримай власні землі"}], "reward": {"gold": 1500, "xp": 1000}, "done": "Твій перший хутір! Курка вже назвала тебе «господарем». Курка розумна."},
	{"id": "settlers", "lvl": 20, "title": "Розділ 26. Люди йдуть до тебе", "lumi": ["Землі без людей — це просто дуже велика клумба.", "Збільш населення своїх земель до 20."], "goals": [{"type": "land_pop", "n": 20, "text": "Населення земель — 20"}], "reward": {"gold": 1500, "xp": 1200}, "done": "Тепер у тебе справжнє селище! Хтось уже свариться через паркан. Розвиток!"},
	{"id": "depths10", "lvl": 20, "title": "Розділ 27. Глибини кличуть", "lumi": ["Під підземеллями — Глибини. Сто рівнів. Я там була раз. Більше не хочу.", "Спустися в Глибинах до 10 рівня."], "goals": [{"type": "depths", "n": 10, "text": "Досягни 10 рівня Глибин"}], "reward": {"gold": 1800, "xp": 1500}, "done": "Десятий рівень! Внизу щось чхнуло. Будь здоров, Глибино."},
	{"id": "rank_c", "lvl": 21, "title": "Розділ 28. Ранг C", "lumi": ["Твоє ім'я вже на дошці пошани гільдії! Поряд з ім'ям кота-талісмана.", "Досягни рангу C."], "goals": [{"type": "rank", "n": 3, "text": "Досягни рангу гільдії C"}], "reward": {"gold": 1600, "xp": 1400}, "done": "Ранг C! Ти — «Сильно Cool»!"},
	{"id": "clan", "lvl": 22, "title": "Розділ 29. Своя родина за вибором", "lumi": ["Час збирати своїх людей! Клан — це скарбниця, зала й вічні суперечки про посуд.", "Заснуй клан у гільдії."], "goals": [{"type": "clan", "n": 1, "text": "Заснуй клан"}], "reward": {"gold": 1500, "xp": 1200}, "done": "Клан засновано! Девіз гарний. Майже такий гарний, як мій."},
	{"id": "love", "lvl": 23, "title": "Розділ 30. Серце героя", "lumi": ["Слухай… навіть герої заслуговують на кохання. Ну, і на когось, хто нагадує пити воду.", "Одружися (вікно Родини, F)."], "goals": [{"type": "married", "n": 1, "text": "Одружися"}], "reward": {"gold": 2000, "xp": 1200}, "done": "ВЕСІЛЛЯ! Я плачу! Ні, це божественний дощ. Ну добре, плачу."},
	{"id": "golems", "lvl": 24, "title": "Розділ 31. Кам'яне серце", "lumi": ["У горах прокинулися големи. Вони повільні, але дуже наполегливі. Як податківці.", "Перемож 12 големів."], "goals": [{"type": "kill_golem", "n": 12, "text": "Перемож 12 големів"}], "reward": {"gold": 1700, "xp": 1500}, "done": "Големи розсипались на гравій. Дороги тепер будуть кращі!"},
	{"id": "war", "lvl": 25, "title": "Розділ 32. Королівська війна", "lumi": ["Темрява сварить королівства між собою. Хаос — її улюблене блюдо.", "Виграй 6 битв з арміями."], "goals": [{"type": "army_win", "n": 6, "text": "Виграй 6 армійських битв"}], "reward": {"gold": 2500, "xp": 2000}, "done": "Шість перемог! Барди вже пишуть пісню. Рима до «Малдраґор» — «жах-і-горе»."},
	{"id": "rich", "lvl": 25, "title": "Розділ 33. Скарбниця героя", "lumi": ["Війна коштує грошей. Як і мої нові крила.", "Назбирай 15 000 золота."], "goals": [{"type": "gold", "n": 15000, "text": "Май 15 000 💰"}], "reward": {"xp": 1800, "ethers": 3}, "done": "Ти багатий(а)! Може, позичиш богині? Ні? Добре."},
	{"id": "depths30", "lvl": 27, "title": "Розділ 34. Глибше в темряву", "lumi": ["У Глибинах ховається древнє знання про Печать.", "Спустися до 30 рівня Глибин."], "goals": [{"type": "depths", "n": 30, "text": "Досягни 30 рівня Глибин"}], "reward": {"gold": 3000, "xp": 2500}, "done": "Тридцятий! Внизу знайшли мою стару чашку. Дякую!"},
	{"id": "rank_b", "lvl": 28, "title": "Розділ 35. Ранг B", "lumi": ["Гільдія шепоче твоє ім'я з острахом. І з любов'ю. І трохи з заздрістю.", "Досягни рангу B."], "goals": [{"type": "rank", "n": 4, "text": "Досягни рангу гільдії B"}], "reward": {"gold": 3000, "xp": 2500}, "done": "Ранг B! «Б» — це «Блискуче»!"},
	{"id": "party3", "lvl": 28, "title": "Розділ 36. Легендарний загін", "lumi": ["Проти Малдраґора самому — ніяк. Збери найсильніших.", "Май трьох супутників у загоні."], "goals": [{"type": "legend", "n": 3, "text": "Маєш 3 супутників у загоні"}], "reward": {"gold": 2500, "xp": 2000}, "done": "Тепер загін — як справжня гільдія героїв! Лише хтось хропе ночами."},
	{"id": "bosses2", "lvl": 29, "title": "Розділ 37. Повелитель босів", "lumi": ["Боси бояться твого імені. Особливо ті, що ще живі.", "Перемож ще 10 босів."], "goals": [{"type": "boss", "n": 13, "text": "Перемож 13 босів загалом"}], "reward": {"gold": 3500, "xp": 3000}, "done": "Боси оголосили страйк. Вимагають безпеки праці."},
	{"id": "pet", "lvl": 30, "title": "Розділ 38. Вірний друг", "lumi": ["Кожному герою потрібен хтось пухнастий. Або лускатий.", "Заведи пітомця (зоокрамниця в стайні)."], "goals": [{"type": "pet", "n": 1, "text": "Заведи пітомця"}], "reward": {"gold": 1500, "xp": 1500}, "done": "Новий друг! Він уже з'їв твій чобіт. Це любов."},
	{"id": "fort", "lvl": 31, "title": "Розділ 39. Мури проти Темряви", "lumi": ["Демони підходять до твоїх земель. Час будувати мури!", "Розвинь землі до Маєтку або вище."], "goals": [{"type": "land_tier", "n": 1, "text": "Землі рівня Маєток"}], "reward": {"gold": 4000, "xp": 3000}, "done": "Тепер у тебе паркан. Паркан — це вже статус!"},
	{"id": "army100", "lvl": 32, "title": "Розділ 40. Армія Світла", "lumi": ["Малдраґор збирає мільйон демонів. Ну, тисячу. Ну, багато.", "Збери військо зі 100 воїнів."], "goals": [{"type": "army", "n": 100, "text": "Військо зі 100 воїнів"}], "reward": {"gold": 4000, "xp": 3000}, "done": "Сто воїнів! Вони навіть марширують в ногу. Майже."},
	{"id": "wyverns", "lvl": 33, "title": "Розділ 41. Небезпечне небо", "lumi": ["Віверни служать Малдраґору як поштарі. Дуже злі поштарі.", "Перемож 10 віверн."], "goals": [{"type": "kill_wyvern", "n": 10, "text": "Перемож 10 віверн"}], "reward": {"gold": 3500, "xp": 3000}, "done": "Пошта Темряви не працює! Малдраґор не отримав свою газету."},
	{"id": "artifacts3", "lvl": 34, "title": "Розділ 42. Колекціонер", "lumi": ["Древні артефакти підсилять Печать. Мабуть. Я не дочитала інструкцію.", "Збери 3 артефакти."], "goals": [{"type": "artifact", "n": 3, "text": "Збери 3 артефакти"}], "reward": {"gold": 4500, "xp": 3500}, "done": "Три артефакти! Вони тихенько співають. Фальшиво."},
	{"id": "rank_a", "lvl": 36, "title": "Розділ 43. Ранг A", "lumi": ["Ти — легенда гільдії. Ну, майже.", "Досягни рангу A."], "goals": [{"type": "rank", "n": 5, "text": "Досягни рангу гільдії A"}], "reward": {"gold": 5000, "xp": 4000}, "done": "Ранг A! «А» — це «А-а-а, який герой!»"},
	{"id": "depths50", "lvl": 38, "title": "Розділ 44. Серце Глибин", "lumi": ["На 50 рівні Глибин спить ключ від Цитаделі. Ну, так написано на стіні. Крейдою.", "Досягни 50 рівня Глибин."], "goals": [{"type": "depths", "n": 50, "text": "Досягни 50 рівня Глибин"}], "reward": {"gold": 6000, "xp": 5000}, "done": "П'ятдесятий рівень! Ключ знайдено. Він виглядає як зубочистка. Але магічна."},
	{"id": "ghosts", "lvl": 39, "title": "Розділ 45. Шепіт мертвих", "lumi": ["Привиди героїв, що загинули в Цитаделі, знають її таємниці. Їх треба… переконати.", "Перемож 20 привидів."], "goals": [{"type": "kill_ghost", "n": 20, "text": "Перемож 20 привидів"}], "reward": {"gold": 5000, "xp": 4500}, "done": "Привиди заспокоїлися й намалювали мапу Цитаделі. Криво, але з душею."},
	{"id": "rich2", "lvl": 40, "title": "Розділ 46. Ціна перемоги", "lumi": ["Флот, зброя, зілля. Війна з Володарем — дороге задоволення.", "Назбирай 50 000 золота."], "goals": [{"type": "gold", "n": 50000, "text": "Май 50 000 💰"}], "reward": {"xp": 5000, "ethers": 5, "potions": 10}, "done": "Скарбниця повна! Тепер не соромно і в Пекло."},
	{"id": "ship", "lvl": 40, "title": "Розділ 47. Через море", "lumi": ["Цитадель — на Демонічному континенті, за морем. Потрібен корабель!", "Купи власний корабель на верфі в порту."], "goals": [{"type": "ship", "n": 1, "text": "Май власний корабель"}], "reward": {"gold": 3000, "xp": 3000}, "done": "Корабель! Назви його на мою честь. «Люмі». Або «Люмі-2». Ні, просто «Люмі»."},
	{"id": "final_prep", "lvl": 42, "title": "Розділ 48. Остання ніч", "lumi": ["Завтра — Цитадель. Сьогодні — підготовка. Відпочинь, обійми рідних, наточи меч.", "Досягни 42 рівня — ти маєш бути сильним(ою), як ніколи."], "goals": [{"type": "lvl", "n": 42, "text": "Досягни 42 рівня"}], "reward": {"gold": 5000, "potions": 10, "ethers": 5}, "done": "Ти готовий(а). Я в тебе вірю. Більше, ніж у свої звіти."},
	{"id": "citadel", "lvl": 44, "title": "Розділ 49. Цитадель Володаря Демонів", "lumi": ["Ось і все, герою. Цитадель Малдраґора стоїть за морем.", "Пройди всі поверхи й перемож його. З Осколками ти знову запечатаєш Темряву."], "goals": [{"type": "citadel", "n": 1, "text": "Перемож Малдраґора в Цитаделі 👿"}], "reward": {"gold": 20000, "xp": 15000}, "done": "ТИ ЗРОБИВ(ЛА) ЦЕ! Володаря Демонів запечатано! Легіони Темряви розбігаються! Я отримаю премію!"},
	{"id": "aftermath", "lvl": 45, "title": "Розділ 50. Світ після бурі", "lumi": ["Темряву запечатано, але королівства ще сваряться, а землі зруйновані.", "Допоможи людям: виконай 10 прохань містян."], "goals": [{"type": "side", "n": 10, "text": "Виконай 10 прохань містян загалом"}], "reward": {"gold": 6000, "xp": 5000}, "done": "Дивосвіт оживає! Люди сміються, діти граються в «героя й Малдраґора». Ти завжди перемагаєш."},
	{"id": "castle", "lvl": 48, "title": "Розділ 51. Замок героя", "lumi": ["Час подумати про спадок. Великий замок для великої історії!", "Розвинь землі до Фортеці або Замку."], "goals": [{"type": "land_tier", "n": 2, "text": "Землі рівня Фортеця"}], "reward": {"gold": 8000, "xp": 6000}, "done": "Твоя фортеця — найкрасивіша в Дивосвіті! Я перевіряла з хмаринки."},
	{"id": "rank_s", "lvl": 50, "title": "Розділ 52. Ранг S", "lumi": ["Залишилось одне — стати найкращим авантюристом в історії.", "Досягни рангу S."], "goals": [{"type": "rank", "n": 6, "text": "Досягни рангу гільдії S"}], "reward": {"gold": 10000, "xp": 8000}, "done": "Ранг S! S — це «Сонечко моє»! …Ой. Це вголос."},
	{"id": "depths100", "lvl": 60, "title": "Розділ 53. Дно Глибин", "lumi": ["Кажуть, на сотому рівні Глибин живе щось старіше за богів. Навіть за мене!", "Досягни 100 рівня Глибин."], "goals": [{"type": "depths", "n": 100, "text": "Досягни 100 рівня Глибин"}], "reward": {"gold": 30000, "xp": 20000}, "done": "Ти на дні світу! Там… моя загублена шпилька для волосся! ДЯКУЮ! Ти — найкращий герой усіх часів!"},
]

## Що каже Малдраґор, коли герой знаходить Осколки.
const LORD_LINES := {
	1: "Хто посмів торкнутися МОЄЇ Печаті?! Ще один ісекайник?! Дев'ятий цього тижня! Тінь моя, принеси мені його голову!",
	2: "Два Осколки?! Досить! Легіоне, на сушу! Спаліть усе довкола цього героя! І принесіть мені чаю.",
	3: "Ти зібрав(ла) усі три… Цікаво. Тоді приходь до мене сам(а). Я зустріну тебе особисто. З усією гостинністю Пекла.",
}

## Прохання містян (побічні квести).
const SIDE_KINDS := ["hunt", "letter", "clear", "hunt", "letter"]
const SIDE_MAX := 3
const ASKERS := [["Бабця Ганя", "👵"], ["Коваль Остап", "🧔"], ["Корчмарка Мотря", "👩‍🍳"], ["Малий Тарасик", "👦"], ["Стражник Іван", "💂"], ["Знахарка Дарина", "🧙‍♀️"], ["Купець Абрахам", "🧑‍💼"], ["Бард Лесик", "🧑‍🎤"], ["Рибалка Степан", "🎣"], ["Монахиня Ірина", "🙏"]]
const HUNT_TEXT := ["Монстри «%s» знову поцупили мою курку! Прожени їх, будь ласка — штук %d.", "Біля села розплодилися «%s». Діти бояться ходити по гриби. Розберешся з %d?", "Мені для зілля треба трофеї: «%s», %d штук. Не питай, яке зілля."]
const LETTER_TEXT := ["Передай листа моїй сестрі в %s. Лише не читай! Там… рецепт пирога. Секретний.", "Віднеси цю посилку в %s. Що всередині? Сюрприз. Воно не кусається. Здебільшого.", "Мій син поїхав до %s і не пише. Передай йому листа й скажи, що мама хвилюється!"]
const CLEAR_TEXT := ["У підземеллі «%s» зник мій кіт. А може, і не кіт. Воно нявкало басом. Зачисти там усе, прошу!", "З «%s» щоночі виють. Сусід каже — привиди, я кажу — бос. Перевір і зачисти.", "У «%s» мій дід заховав скарб. А тепер там живуть монстри. Зачисти — і половина скарбу твоя!"]


static func st() -> Dictionary:
	if not (Game.state.get("saga") is Dictionary):
		Game.state.saga = {"ch": 0, "given": -1, "prog": {}, "shards": [], "got": [], "side": [], "side_done": 0,
			"towns": [], "legion": -1, "lord": "", "lord_n": 0, "hunters_day": 0, "done": false, "boards": {}}
	var s: Dictionary = Game.state.saga
	for k in ["side", "towns", "shards", "got"]:
		if not (s.get(k) is Array):
			s[k] = []
	if not (s.get("boards") is Dictionary):
		s.boards = {}
	return s


static func chapter() -> Dictionary:
	var s := st()
	if bool(s.done) or int(s.ch) >= CHAPTERS.size():
		return {}
	return CHAPTERS[int(s.ch)]


## Розділ, який Люмі ще не оголосила, але вже пора (герой доріс до рівня).
static func pending(p: Dictionary) -> Dictionary:
	var s := st()
	var C := chapter()
	if C.is_empty() or int(s.given) >= int(s.ch):
		return {}
	if int(p.lvl) < int(C.lvl):
		return {}
	return C


## Люмі оголосила розділ — цілі починають рахуватися.
static func accept(wd: WorldData) -> void:
	var s := st()
	s.given = int(s.ch)
	s.prog = {}
	var C := chapter()
	if C.id == "seal" and (s.shards as Array).is_empty():
		s.shards = pick_shards(wd)


## Три підземелля з Осколками: різні держави, рівні десь 10 / 16 / 22.
static func pick_shards(wd: WorldData) -> Array:
	var out: Array = []
	var used_realm := {}
	for want in [10, 16, 22]:
		var best := -1
		var bd := 999
		for d in wd.dungeons:
			if d.get("final", false) or str(d.type) == "hellgate" or out.has(int(d.id)):
				continue
			if int(d.get("barony", -1)) < 0:
				continue
			var rid := int(wd.baronies[int(d.barony)].owner)
			var cost := absi(int(d.level) - want) + (6 if used_realm.has(rid) else 0)
			if cost < bd:
				bd = cost
				best = int(d.id)
		if best >= 0:
			out.append(best)
			used_realm[int(wd.baronies[int(wd.dungeons[best].barony)].owner)] = true
	return out


static func is_shard(did: int) -> bool:
	return st().shards.any(func(x): return int(x) == did)


static func shards_got() -> int:
	return (st().got as Array).size()


## Поточне значення цілі.
static func value(g: Dictionary, p: Dictionary) -> int:
	var s := st()
	match str(g.type):
		"shard":
			return shards_got()
		"lvl":
			return int(p.lvl)
		"legend":
			return Bonds.party().size()
		"side":
			return int(s.side_done)
		"guild_reg":
			return 1 if Guild.registered() else 0
		"rank":
			return Guild.rank_i(Guild.state())
		"house":
			return 0 if Estate.house().is_empty() else 1
		"annex":
			return 0 if Estate.house().is_empty() else (Estate.house().get("annex", []) as Array).size()
		"land":
			return 0 if Estate.land().is_empty() else 1
		"land_pop":
			return 0 if Estate.land().is_empty() else int(Estate.land().get("pop", 0))
		"land_tier":
			return -1 if Estate.land().is_empty() else int(Estate.land().get("tier", 0))
		"married":
			return 1 if Family.married() else 0
		"mount":
			return (Travel.st().get("mounts", []) as Array).size()
		"ship":
			return 1 if Travel.has_ship() else 0
		"army":
			return Army.count()
		"army_win":
			return int(Army.st().get("wins", 0))
		"artifact":
			return Artifacts.owned(p).size()
		"pet":
			return Pets.owned(p).size()
		"bestiary":
			return Bestiary.book(p).size()
		"clan":
			return 1 if Clan.has() else 0
		"gold":
			return int(p.gold)
		"depths":
			var m := 0
			var dd = p.get("depths", {})
			if dd is Dictionary:
				for k in dd:
					m = maxi(m, int(dd[k].get("max", 0)))
			return m
		"legion":
			var v := int(s.prog.get("legion", 0))
			if v == 0 and int(s.legion) >= 0 and pol_ref != null and not pol_ref.P.armies.any(func(a): return int(a.id) == int(s.legion)):
				v = 1
			return v
		"boss", "roam":
			return int(s.get("tot", {}).get(str(g.type), 0))
		_:
			return int(s.prog.get(str(g.type), 0))


static func goal_done(g: Dictionary, p: Dictionary) -> bool:
	return value(g, p) >= int(g.n)


## Подія для сюжету й прохань. kind: town / kills / kill / guild / dungeon / legion / citadel.
## Повертає рядки для тостів.
static func note(kind: String, data: Dictionary = {}) -> Array:
	var s := st()
	var out: Array = []
	if kind == "town":
		var bid := int(data.get("id", -1))
		if not s.towns.any(func(x): return int(x) == bid):
			s.towns.append(bid)
			_bump("town", 1)
	elif kind == "kill":
		_bump("kills", 1)
		_bump("kill_" + str(data.get("kind", "")), 1)
		if data.get("boss", false):
			_bump_total("boss")
	elif kind != "":
		_bump(kind, int(data.get("n", 1)))
	out.append_array(_side_note(kind, data))
	return out


## Лічильник, що не скидається між розділами (боси, зграї).
static func _bump_total(key: String) -> void:
	var s := st()
	if not (s.get("tot") is Dictionary):
		s.tot = {}
	s.tot[key] = int(s.tot.get(key, 0)) + 1


static func _bump(key: String, n: int) -> void:
	var s := st()
	if int(s.given) != int(s.ch):
		return
	s.prog[key] = int(s.prog.get(key, 0)) + n


## Чи можна закрити поточний розділ.
static func ready(p: Dictionary) -> bool:
	var C := chapter()
	if C.is_empty() or int(st().given) != int(st().ch):
		return false
	for g in C.goals:
		if not goal_done(g, p):
			return false
	return true


## Закрити розділ: нагорода й перехід до наступного. Повертає {title, text, reward}.
static func complete(p: Dictionary) -> Dictionary:
	var s := st()
	var C := chapter()
	var R: Dictionary = C.reward
	var parts: Array = []
	if R.has("gold"):
		p.gold = int(p.gold) + int(R.gold)
		parts.append("+%d 💰" % int(R.gold))
	if R.has("xp"):
		Player.add_xp(p, int(R.xp))
		parts.append("+%d досвіду" % int(R.xp))
	if R.has("potions"):
		p.potions = int(p.potions) + int(R.potions)
		parts.append("+%d 🧪" % int(R.potions))
	if R.has("ethers"):
		p.ethers = int(p.ethers) + int(R.ethers)
		parts.append("+%d 💧" % int(R.ethers))
	if C.id == "citadel":
		s.done = true
		parts.append("👑 титул «Печатник Темряви»")
		p.title = "Печатник Темряви"
	s.ch = int(s.ch) + 1
	s.prog = {}
	return {"title": C.title, "text": C.done, "reward": " · ".join(PackedStringArray(parts))}


## Після зачистки підземелля: Осколок / Цитадель. Повертає {shard: n, lord: репліка} або {}.
static func on_dungeon_cleared(did: int, final: bool) -> Dictionary:
	var s := st()
	var res := {}
	if final:
		_bump("citadel", 1)
		res.citadel = true
	if is_shard(did) and not s.got.any(func(x): return int(x) == did):
		s.got.append(did)
		var n := shards_got()
		res.shard = n
		res.lord = LORD_LINES.get(n, "")
		s.lord_n = n
		s.lord = "shadow" if n == 1 else ("legion" if n == 2 else "")
	return res


## Малдраґор відповідає: після 1-го Осколка — Тінь у засідці, після 2-го — легіон біля героя.
## Повертає "shadow"/"legion"/"" і скидає чергу.
static func take_lord_attack() -> String:
	var s := st()
	var a := str(s.get("lord", ""))
	s.lord = ""
	return a


static func shadow_fight(p: Dictionary) -> Dictionary:
	return {"arena": ["hellgate", "imp"], "name": "Тінь Малдраґора", "n": 6, "elite": true, "add": 2}


## Легіон для розділу 5: з'являється біля героя, генерал б'ється в справжньому бою.
static func spawn_legion(pol: Politics, wd: WorldData, hero_cell: Vector2, tag: String) -> Dictionary:
	if int(pol.P.demon_id) < 0:
		return {}
	var best: Dictionary = {}
	var bd := INF
	for b in wd.baronies:
		if pol.is_demon(int(b.owner)) or str(b.type) == "capital":
			continue
		var d := hero_cell.distance_to(Vector2(b.x, b.y))
		if d > 4.0 and d < bd:
			bd = d
			best = b
	if best.is_empty():
		return {}
	var p := Player.ensure(Game.state)
	var size := roundf(1800 + int(p.lvl) * 220)
	var a := pol._new_army(int(pol.P.demon_id), size, int(best.id), tag, {"morale": 1.2, "icon": "demon", "born": int(pol.P.day), "saga": true})
	pol.log_event(int(pol.P.day), "😈 %s висадився біля %s. Малдраґор шукає героя!" % [tag, best.name], "war", [best.owner])
	if tag.begins_with("Чорний"):
		st().legion = int(a.id)
	return a


static func legion_fight(p: Dictionary, a: Dictionary) -> Dictionary:
	return {"arena": ["hellgate", "golem"], "name": "Генерал легіону «%s»" % str(a.name), "n": 8, "elite": true, "add": 3}


## Армія з легіону розбита в бою з генералом.
static func legion_beaten(pol: Politics, aid: int) -> void:
	for a in pol.P.armies.duplicate():
		if int(a.id) == aid:
			pol.P.armies.erase(a)
	if int(st().legion) == aid:
		_bump("legion", 1)


## Після Цитаделі темрява слабне.
static func weaken_darkness(pol: Politics) -> void:
	for a in pol.P.armies:
		if pol.is_demon(int(a.realm)):
			a.size = floorf(float(a.size) * 0.3)


## Мисливці Темряви: після 3-го Осколка раз на ~25 днів Малдраґор шле зграю по слід героя.
static func hunters_due(day: int) -> bool:
	var s := st()
	if bool(s.done) or shards_got() < 1:
		return false
	if int(s.hunters_day) == 0:
		s.hunters_day = day + 12
	if day >= int(s.hunters_day):
		s.hunters_day = day + 22 + randi() % 10
		return true
	return false


# ---------------------------------------------------------------- цілі на мапі й підказки

## Цілі сюжету для трекера (Nav.goals): {name, cell, done, main}.
static func nav_goals(wd: WorldData, pol: Politics, hero: Vector2, p: Dictionary) -> Array:
	var out: Array = []
	var C := chapter()
	if not C.is_empty() and int(st().given) == int(st().ch):
		for g in C.goals:
			if goal_done(g, p):
				continue
			var c := target_cell(g, wd, pol, hero, p)
			out.append({"name": "📜 %s (%d/%d)" % [g.text, value(g, p), int(g.n)], "cell": c, "done": false, "main": true})
	for q in st().side:
		var c2 := Vector2i(int(q.cell[0]), int(q.cell[1])) if q.get("cell") is Array else Vector2i(-1, -1)
		out.append({"name": "%s %s" % [q.icon, side_line(q)], "cell": c2, "done": false})
	return out


static func target_cell(g: Dictionary, wd: WorldData, pol: Politics, hero: Vector2, p: Dictionary) -> Vector2i:
	match str(g.type):
		"town":
			var best := Vector2i(-1, -1)
			var bd := INF
			for b in wd.baronies:
				if st().towns.any(func(x): return int(x) == int(b.id)) or Defs.SETTLEMENT[b.type].services.is_empty():
					continue
				var d := hero.distance_to(Vector2(b.x, b.y))
				if d < bd:
					bd = d
					best = Vector2i(b.x, b.y)
			return best
		"dungeon", "kills":
			var best2 := Vector2i(-1, -1)
			var bd2 := INF
			for d in wd.dungeons:
				if d.get("final", false) or str(d.type) == "hellgate" or int(d.level) > int(p.lvl) + 2 or p.cleared.has(int(d.id)) or p.cleared.has(float(d.id)):
					continue
				var dd := hero.distance_to(Vector2(d.x, d.y))
				if dd < bd2:
					bd2 = dd
					best2 = Vector2i(d.x, d.y)
			return best2
		"guild", "guild_reg":
			var best3 := Vector2i(-1, -1)
			var bd3 := INF
			for b in wd.baronies:
				if not Defs.SETTLEMENT[b.type].services.has("Гільдія"):
					continue
				var d3 := hero.distance_to(Vector2(b.x, b.y))
				if d3 < bd3:
					bd3 = d3
					best3 = Vector2i(b.x, b.y)
			return best3
		"shard":
			var best4 := Vector2i(-1, -1)
			var bd4 := INF
			for sid in st().shards:
				if st().got.any(func(x): return int(x) == int(sid)):
					continue
				var D: Dictionary = wd.dungeons[int(sid)]
				var d4 := hero.distance_to(Vector2(D.x, D.y))
				if d4 < bd4:
					bd4 = d4
					best4 = Vector2i(D.x, D.y)
			return best4
		"legion":
			if pol != null:
				for a in pol.P.armies:
					if int(a.id) == int(st().legion):
						var pc := pol.moving_pos(int(a.node), a.path, float(a.prog))
						return Vector2i(pc)
		"citadel":
			for d in wd.dungeons:
				if d.get("final", false):
					return Vector2i(d.x, d.y)
		"roam":
			var best5 := Vector2i(-1, -1)
			var bd5 := INF
			for r in Roamers.list():
				var d5 := hero.distance_to(Vector2(float(r.x), float(r.y)))
				if d5 < bd5:
					bd5 = d5
					best5 = Vector2i(int(r.x), int(r.y))
			return best5
		"boss":
			return target_cell({"type": "dungeon"}, wd, pol, hero, p)
		"depths":
			var best7 := Vector2i(-1, -1)
			var bd7 := INF
			for did in Great.ids():
				var D7: Dictionary = wd.dungeons[int(did)]
				var d7 := hero.distance_to(Vector2(D7.x, D7.y))
				if d7 < bd7:
					bd7 = d7
					best7 = Vector2i(D7.x, D7.y)
			return best7
	if str(g.type).begins_with("kill_"):
		var kind := str(g.type).substr(5)
		var best6 := Vector2i(-1, -1)
		var bd6 := INF
		for d in wd.dungeons:
			if d.get("final", false) or not (DungeonGen.POOLS.get(str(d.type), []) as Array).has(kind):
				continue
			var d6 := hero.distance_to(Vector2(d.x, d.y))
			if d6 < bd6:
				bd6 = d6
				best6 = Vector2i(d.x, d.y)
		return best6
	return Vector2i(-1, -1)


## Підказка Люмі: куди йти, щоб просунутися.
static func hint(g: Dictionary, p: Dictionary) -> String:
	match str(g.type):
		"town":
			return "Іди дорогами — вони ведуть до міст. Біля поселення тисни E, щоб увійти."
		"kills":
			return "Монстри живуть у підземеллях і бродять зграями мапою. Підземелля — значки на мапі, E — увійти."
		"guild":
			return "Гільдія є в містах і столицях. Бери завдання на дошці, виконуй і повертайся здати."
		"guild_reg":
			return "Зайди в гільдію авантюристів у містечку чи місті — реєстраторка видасть картку (внесок 20 💰)."
		"dungeon":
			return "Обери підземелля свого рівня (рівень видно при наведенні). Бос — на останньому поверсі."
		"shard":
			return "Підземелля з Осколками позначені 🔱. Деякі — далеко, бери карету чи коня. Рівень там високий — прокачайся!"
		"legion":
			return "Чорний Легіон — червона рогата армія на мапі. Підійди ближче й тисни E — битимешся з генералом."
		"citadel":
			return "Цитадель — на Демонічному континенті. Плисти можна з гавані портового міста або власним кораблем."
		"side":
			return "Прохання містян — у таверні будь-якого поселення (кнопка «📜 Прохання містян»)."
		"rank":
			return "Ранг росте від очок гільдії: здавай завдання й контракти на дошці."
		"house", "annex":
			return "Дім купують у «Маєтках» містечок і міст; прибудови — у самому домі."
		"land", "land_pop", "land_tier":
			return "Землі видає канцелярія при дворі (ранг D+). Поселенців запрошують у Садибі твоїх земель."
		"married":
			return "Підніми серце з легендою до максимуму або знайди пару при дворі, потім — вікно Родини (F)."
		"mount":
			return "Стайні є в містечках, містах і фортецях."
		"ship":
			return "Верф — у гавані портового міста."
		"army", "army_win":
			return "Казарма — у фортецях і містах. Ворожі армії видно на мапі: підійди й тисни E."
		"artifact":
			return "Артефакти лежать у скринях босів деяких підземель."
		"pet":
			return "Зоокрамниця — у стайні."
		"bestiary", "kills", "boss":
			return "Сторінки бестіарію відкриваються за перемоги над новими монстрами. Боси — на останніх поверхах."
		"roam":
			return "Зграї бродять мапою — значки монстрів з підписом. Підійди впритул, і почнеться бій."
		"clan":
			return "Клан засновують у гільдії (потрібні рівень і ранг)."
		"gold":
			return "Золото — з підземель, завдань, караванів і продажу трофеїв."
		"depths":
			return "Глибини на 100 рівнів є лише в семи Великих підземеллях (значок 🌀 на мапі, про них пліткують у тавернах)."
		"lvl":
			return "Прокачуйся в підземеллях і на завданнях."
		"legend":
			return "Легенди зустрічаються в містах і після перемог. Підніми з ними серце й поклич у загін (U)."
	if str(g.type).begins_with("kill_"):
		return "Цих монстрів більше в підземеллях відповідного типу й у мандрівних зграях."
	return ""


# ---------------------------------------------------------------- прохання містян

static func board(wd: WorldData, b: Dictionary, p: Dictionary) -> Array:
	var s := st()
	var day := Game.day_of(float(Game.state.get("minutes", 0.0)))
	var key := "%d:%d" % [int(b.id), day / 7]
	var taken: Array = s.boards.get(key, [])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(wd.world_seed) * 7919 + int(b.id) * 104729 + (day / 7) * 31
	var out: Array = []
	for i in 3:
		var kind: String = SIDE_KINDS[rng.randi() % SIDE_KINDS.size()]
		var who: Array = ASKERS[rng.randi() % ASKERS.size()]
		var q := {"uid": "%s:%d" % [key, i], "kind": kind, "who": who[0], "icon": who[1], "from": int(b.id), "have": 0,
			"gold": 60 + int(p.lvl) * 22 + rng.randi() % 40, "xp": 40 + int(p.lvl) * 18}
		match kind:
			"hunt":
				var pool: Array = DungeonGen.POOLS.get(_dtype_near(wd, b), DungeonGen.POOLS.goblin)
				var mk: String = pool[rng.randi() % pool.size()]
				q.target = mk
				q.need = 4 + rng.randi() % 5
				q.text = HUNT_TEXT[rng.randi() % HUNT_TEXT.size()] % [str(DungeonGen.MONSTERS[mk].name), int(q.need)]
				q.cell = []
			"letter":
				var cand: Array = wd.baronies.filter(func(o): return int(o.id) != int(b.id) and not Defs.SETTLEMENT[o.type].services.is_empty() and o.land == b.land and Vector2(o.x - b.x, o.y - b.y).length() > 12 and Vector2(o.x - b.x, o.y - b.y).length() < 70)
				if cand.is_empty():
					continue
				var T: Dictionary = cand[rng.randi() % cand.size()]
				q.target = int(T.id)
				q.need = 1
				q.text = LETTER_TEXT[rng.randi() % LETTER_TEXT.size()] % T.name
				q.cell = [int(T.x), int(T.y)]
				q.gold = int(q.gold) + int(Vector2(T.x - b.x, T.y - b.y).length() * 2)
			"clear":
				var dg: Array = wd.dungeons.filter(func(d): return not d.get("final", false) and str(d.type) != "hellgate" and int(d.level) <= int(p.lvl) + 3 and Vector2(d.x - b.x, d.y - b.y).length() < 50 and int(wd.comp[int(d.cell)]) == int(b.land))
				if dg.is_empty():
					continue
				var D: Dictionary = dg[rng.randi() % dg.size()]
				q.target = int(D.id)
				q.need = 1
				q.text = CLEAR_TEXT[rng.randi() % CLEAR_TEXT.size()] % D.name
				q.cell = [int(D.x), int(D.y)]
				q.gold = int(q.gold) * 2
				q.xp = int(q.xp) * 2
		q.taken = taken.has(q.uid) or s.side.any(func(x): return str(x.uid) == str(q.uid))
		out.append(q)
	return out


static func _dtype_near(wd: WorldData, b: Dictionary) -> String:
	var best := "goblin"
	var bd := INF
	for d in wd.dungeons:
		if str(d.type) == "hellgate":
			continue
		var dd := Vector2(d.x - b.x, d.y - b.y).length()
		if dd < bd:
			bd = dd
			best = str(d.type)
	return best


static func take_side(q: Dictionary) -> String:
	var s := st()
	if s.side.size() >= SIDE_MAX:
		return "Більше %d прохань одночасно не втримаєш — і так голова пухне." % SIDE_MAX
	var key: String = str(q.uid).rsplit(":", true, 1)[0]
	if not s.boards.has(key):
		s.boards[key] = []
	s.boards[key].append(q.uid)
	var c := q.duplicate(true)
	c.erase("taken")
	s.side.append(c)
	return ""


static func drop_side(i: int) -> void:
	st().side.remove_at(i)


static func side_line(q: Dictionary) -> String:
	match str(q.kind):
		"hunt":
			return "%s: %s — %d/%d" % [q.who, DungeonGen.MONSTERS[str(q.target)].name, int(q.have), int(q.need)]
		"letter":
			return "%s: лист до міста" % q.who
		"clear":
			return "%s: зачистити підземелля" % q.who
	return str(q.who)


static func _side_note(kind: String, data: Dictionary) -> Array:
	var s := st()
	var out: Array = []
	var keep: Array = []
	var p := Player.ensure(Game.state)
	for q in s.side:
		var hit := false
		match str(q.kind):
			"hunt":
				hit = kind == "kill" and str(data.get("kind", "")) == str(q.target)
			"letter":
				hit = kind == "town" and int(data.get("id", -1)) == int(q.target)
			"clear":
				hit = kind == "dungeon" and int(data.get("id", -1)) == int(q.target)
		if hit:
			q.have = int(q.have) + 1
		if int(q.have) >= int(q.need):
			p.gold = int(p.gold) + int(q.gold)
			Player.add_xp(p, int(q.xp))
			s.side_done = int(s.side_done) + 1
			out.append("%s Прохання виконано! %s дякує: +%d 💰 · +%d досвіду" % [q.icon, q.who, int(q.gold), int(q.xp)])
		else:
			keep.append(q)
	s.side = keep
	return out
