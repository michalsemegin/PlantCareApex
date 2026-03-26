# 🌿 PlantCare

Aplikacja webowa do zarządzania roślinami doniczkowymi, zbudowana w **Oracle APEX** (wersja 24.2) z bazą danych Oracle.

## Opis projektu

PlantCare to system umożliwiający użytkownikom śledzenie swoich roślin, planowanie zadań pielęgnacyjnych (podlewanie, nawożenie, przycinanie, przesadzanie, zwalczanie szkodników) oraz otrzymywanie powiadomień o nadchodzących lub przeterminowanych zadaniach. Aplikacja jest dostępna jako PWA (Progressive Web App), co umożliwia instalację na urządzeniach mobilnych.

## Struktura plików

| Plik | Opis |
|------|------|
| `final_relacje.sql` | Definicje tabel — schemat relacyjny bazy danych |
| `final_dane.sql` | Dane przykładowe (seed data) |
| `final_views.sql` | Widoki SQL (`V_MY_PLANTS`, `V_MY_TASKS`) |
| `funkcje_procedury_apex.sql` | Funkcje, procedury PL/SQL oraz wyzwalacze |
| `f171.sql` | Pełny eksport aplikacji Oracle APEX (Application ID: 171) |
| `schemat_relacyjny.png` | Schemat relacyjny bazy danych (diagram) |
| `diagram_encji.png` | Diagram encji (ERD) |

## Schemat bazy danych

Aplikacja korzysta z następujących tabel:

- **`App_users`** – konta użytkowników (email, hasło, imię, nazwisko)
- **`Species`** – gatunki roślin (wymagania świetlne, wodne, trudność uprawy)
- **`Rooms`** – pokoje/lokalizacje (poziom nasłonecznienia, wilgotność)
- **`Soils`** – typy podłoży (drenaż, opis)
- **`Pots`** – doniczki (materiał, średnica, kolor)
- **`Plants`** – rośliny użytkownika (powiązane z gatunkiem, pokojem, podłożem, doniczką)
- **`Tasks`** – zadania pielęgnacyjne (typ, data, status: Pending / Completed / Missed)
- **`Care_histories`** – historia wykonanych zadań
- **`Notifications`** – powiadomienia powiązane z zadaniami

## Funkcjonalności aplikacji

- 🔐 Rejestracja i logowanie użytkowników (własny mechanizm uwierzytelniania APEX)
- 🌱 Zarządzanie roślinami (dodawanie, edycja, usuwanie)
- 📋 Planowanie zadań pielęgnacyjnych z przypomnieniami
- 📅 Kalendarz zadań
- 🔔 System powiadomień (w tym licznik nieprzeczytanych)
- 🏠 Zarządzanie pokojami, gatunkami, podłożami i doniczkami
- 🔍 Sprawdzanie zgodności rośliny z pokojem (wymagania świetlne)
- ⚙️ Automatyczna codzienna konserwacja (DBMS_SCHEDULER: godz. 6:00)

## Widoki SQL

| Widok | Opis |
|-------|------|
| `V_MY_PLANTS` | Rośliny użytkownika wzbogacone o dane gatunku i doniczki |
| `V_MY_TASKS` | Zadania użytkownika z nazwą rośliny i flagą przeterminowania |

## Kluczowe procedury i funkcje PL/SQL

| Obiekt | Typ | Opis |
|--------|-----|------|
| `apex_authenticate` | Funkcja | Walidacja logowania |
| `register_user` | Procedura | Rejestracja nowego użytkownika |
| `add_plant` / `update_plant` / `delete_plant` | Procedury | CRUD dla roślin |
| `add_task` / `complete_task` / `delete_task` | Procedury | Zarządzanie zadaniami |
| `generate_watering_task` | Procedura | Automatyczne tworzenie zadania podlewania na podstawie gatunku |
| `update_missed_tasks` | Procedura | Zmiana statusu przeterminowanych zadań na `Missed` |
| `generate_notifications` | Procedura | Generowanie przypomnień na N godzin do przodu |
| `check_room_compatibility` | Funkcja | Sprawdzenie dopasowania rośliny do pokoju |
| `get_unread_notifications_count` | Funkcja | Liczba nieprzeczytanych powiadomień |
| `daily_maintenance` | Procedura | Dzienna konserwacja (scheduler) |
| `trg_create_notification` | Wyzwalacz | Automatyczne powiadomienie po dodaniu zadania |

## Wdrożenie

### Wymagania

- Oracle Database (18c lub nowsza)
- Oracle APEX 24.2

### Kolejność instalacji

1. Utwórz tabele i klucze obce:
   ```sql
   @final_relacje.sql
   ```

2. Załaduj dane przykładowe:
   ```sql
   @final_dane.sql
   ```

3. Utwórz widoki:
   ```sql
   @final_views.sql
   ```

4. Zainstaluj funkcje, procedury i wyzwalacze:
   ```sql
   @funkcje_procedury_apex.sql
   ```

5. Zaimportuj aplikację APEX:
   - W Oracle APEX przejdź do **App Builder → Import**
   - Wybierz plik `f171.sql`
   - Uruchom skrypt jako właściciel schematu (`WKSP_WS160235`)

## Autor

Michał Segegin — projekt akademicki, semestr 5  
`michal.semegin@student.put.poznan.pl`
