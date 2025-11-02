# Analyse - lendert-ruben

## ERD (stermodel)

![ERD](images/ERD_V2.jpg)

## Analyse – lendert (S1)

**S1-dimensies:**

- DimDate
- DimSeason
- DimRain

## Analyse – Ruben (S2)

**S2-dimensies:**
- DimUser
- DimTreasureType

---

## Attribuut Mapping

### DimDate

| Column               | Source (from Date)                                | SCD Type |
|----------------------|---------------------------------------------------|----------|
| DateSurKey           | `row_number() OVER (ORDER BY Date)`               | 1        |
| DateId               | `date_format(Date, 'yyyyMMdd')`                   | 1        |
| calenderDate         | `Date`                                            | 1        |
| CalenderYear         | `year(Date)`                                      | 1        |
| CalenderMonth        | `month(Date)`                                     | 1        |
| MonthOfYear          | `month(Date)`                                     | 1        |
| CalenderDay          | `dayofmonth(Date)`                                | 1        |
| DayOfWeek            | `dayofweek(Date)`                                 | 1        |
| DayOfWeekStartMonday | `dayofweek(Date)`                                 | 1        |
| IsWeekDay            | `case when dayofweek(Date) < 6 then 1 else 0 end` | 1        |
| DayOfMonth           | `dayofmonth(Date)`                                | 1        |
| IsLastDayOfMonth     | `last_day(Date) = Date`                           | 1        |
| DayOfYear            | `dayofyear(Date)`                                 | 1        |
| WeekOfYearIso        | `weekofyear(Date)`                                | 1        |
| QuarterOfYear        | `quarter(Date)`                                   | 1        |

---

### DimRain

| Column     | Source                             | SCD Type |
|------------|------------------------------------|----------|
| RainSurKey | Surrogaatsleutel (Delta identity)  | 1        |
| Category   | Weather API/table (`weather.type`) | 1        |

---

### DimSeason

| Column       | Source                            | SCD Type |
|--------------|-----------------------------------|----------|
| SeasonSurKey | Surrogaatsleutel (Delta identity) | 1        |
| Name         | Spring, summer, fall, winter      | 1        |

---

### DimUser

| Column           | Source                               | SCD Type |
|------------------|--------------------------------------|----------|
| UserSurKey       | Surrogaatsleutel (Delta identity)    | 1        |
| userKey          | user_table.id                        | 1        |
| first_name       | user_table.first_name                | 1        |
| last_name        | user_table.last_name                 | 1        |
| mail             | user_table.mail                      | 1        |
| city             | FK tbl city.city_id                  | 1        |
| country          |                                      | 1        |
| experience_level | Aantal "found" logs geplaatst        | 1        |
| dedicator        | Beheert een Cache (treasure.ownerId) | 1        |
| scd_start        | SCD2 logic (job runtime)             | 2        |
| scd_end          | SCD2 logic (default/end date)        | 2        |
| md5              | hash                                 | 2        |

---

### DimTreasureType

| Column             | Source                                                                                 | SCD Type |
|--------------------|----------------------------------------------------------------------------------------|----------|
| TreasureTypeSurKey | Surrogaatsleutel (Delta identity)                                                      | 1        |
| TreasureTypeKey    | treasure.id                                                                            | 1        |
| difficulty         | treasure.difficulty                                                                    | 1        |
| size               | aantal stages binnen treasure (SUM in treasure_stages where treasure_id = treasure.id) | 1        |
| terrain            | treasure.terrain                                                                       | 1        |

---



### FactTreasureFound

| Column             | Source                                                             | SCD Type |
|--------------------|--------------------------------------------------------------------|----------|
| FactTreasureId     | PK                                                                 | 1        |
| DateSurKey         | FK → DimDate.DateSurKey                                            | 1        |
| RainSurKey         | FK → DimRain.RainSurKey                                            | 1        |
| SeasonSurKey       | FK → DimSeason.SeasonSurKey                                        | 1        |
| UserSurKey         | FK → DimUser.UserSurKey                                            | 1        |
| TreasureTypeSurKey | FK → DimTreasureType.TreasureTypeSurKey                            | 1        |
| DurationMinutes    | Verchil tussen treasure_log.session_start en treasure_log.log_time | 1        |
| Value              | Altijd waarde 1                                                    | 1        |
| CreatedAt          | Huidig tijdstip                                                    | 1        |
| md5                | Afgeleid: md5(concat(DateSurKey, RainSurKey, SeasonSurKey))        | 1        |

---