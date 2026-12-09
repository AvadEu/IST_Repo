-- zad5 widok tymczasowy (na bazach kursowych tylko SELECT); KOTY_Z_DOD = COUNT(myszy_extra) pomija NULL
CREATE OR REPLACE TEMP VIEW v_bandy_stat AS
SELECT nazwa                                  AS nazwa_bandy,
       TRIM_SCALE(ROUND(AVG(przydzial_myszy), 2)) AS sre_spoz,
       MAX(przydzial_myszy)                   AS max_spoz,
       MIN(przydzial_myszy)                   AS min_spoz,
       COUNT(*)                               AS koty,
       COUNT(myszy_extra)                     AS koty_z_dod
FROM Kocury
         JOIN Bandy USING (nr_bandy)
GROUP BY nazwa;

SELECT * FROM v_bandy_stat;

-- psql: \prompt czyta wartosc z klawiatury (w DataGrip wystarczy samo :pseudo)
\prompt 'Podaj pseudonim: ' pseudo
SELECT k.pseudo                                  AS "PSEUDONIM",
       k.imie                                    AS "IMIE",
       k.funkcja                                 AS "FUNKCJA",
       k.przydzial_myszy                         AS "ZJADA",
       'OD ' || v.min_spoz || ' DO ' || v.max_spoz AS "GRANICE SPOZYCIA",
       k.w_stadku_od                             AS "LOWI OD"
FROM Kocury k
         JOIN Bandy b ON k.nr_bandy = b.nr_bandy
         JOIN v_bandy_stat v ON b.nazwa = v.nazwa_bandy
WHERE k.pseudo = :'pseudo';


-- zad6 pierwsze n miejsc; miejsce = 1 + liczba ROZNYCH wiekszych spozyc (remis = to samo miejsce)
\prompt 'Prosze podac wartosc dla n: ' n

-- zad6 a) podzapytanie skorelowane
SELECT pseudo AS "PSEUDO", przydzial_myszy + COALESCE(myszy_extra, 0) AS "ZJADA"
FROM Kocury k
WHERE (SELECT COUNT(DISTINCT przydzial_myszy + COALESCE(myszy_extra, 0))
       FROM Kocury
       WHERE przydzial_myszy + COALESCE(myszy_extra, 0) > k.przydzial_myszy + COALESCE(k.myszy_extra, 0)) < :n
ORDER BY 2 DESC;

-- zad6 b) PostgreSQL nie ma ROWNUM - odpowiednikiem jest LIMIT na posortowanej liscie roznych spozyc
SELECT pseudo AS "PSEUDO", przydzial_myszy + COALESCE(myszy_extra, 0) AS "ZJADA"
FROM Kocury
WHERE przydzial_myszy + COALESCE(myszy_extra, 0) IN (SELECT DISTINCT przydzial_myszy + COALESCE(myszy_extra, 0)
                                                     FROM Kocury
                                                     ORDER BY 1 DESC
                                                     LIMIT :n)
ORDER BY 2 DESC;

-- zad6 c) samozlaczenie: miejsce = liczba roznych spozyc >= wlasnego (k2 obejmuje takze k1)
SELECT k1.pseudo AS "PSEUDO", k1.przydzial_myszy + COALESCE(k1.myszy_extra, 0) AS "ZJADA"
FROM Kocury k1
         JOIN Kocury k2 ON k2.przydzial_myszy + COALESCE(k2.myszy_extra, 0) >=
                           k1.przydzial_myszy + COALESCE(k1.myszy_extra, 0)
GROUP BY k1.pseudo
HAVING COUNT(DISTINCT k2.przydzial_myszy + COALESCE(k2.myszy_extra, 0)) <= :n
ORDER BY 2 DESC;

-- zad6 d) funkcja analityczna DENSE_RANK (RANK liczylby miejsca z przeskokami)
SELECT pseudo AS "PSEUDO", zjada AS "ZJADA"
FROM (SELECT pseudo,
             przydzial_myszy + COALESCE(myszy_extra, 0)                                   AS zjada,
             DENSE_RANK() OVER (ORDER BY przydzial_myszy + COALESCE(myszy_extra, 0) DESC) AS miejsce
      FROM Kocury) t
WHERE miejsce <= :n
ORDER BY 2 DESC;


-- zad7 Bandy LEFT JOIN Kocury -> takze ROCKERSI; FILTER bez dopasowan -> NULL (pusta komorka)
-- lista funkcji wpisana na sztywno - SQL wymaga znanej z gory listy kolumn
CREATE OR REPLACE TEMP VIEW v_bandy_funkcje AS
SELECT b.nazwa,
       SUM(zjada) FILTER (WHERE funkcja = 'SZEFUNIO') AS szefunio,
       SUM(zjada) FILTER (WHERE funkcja = 'BANDZIOR') AS bandzior,
       SUM(zjada) FILTER (WHERE funkcja = 'LOWCZY')   AS lowczy,
       SUM(zjada) FILTER (WHERE funkcja = 'LAPACZ')   AS lapacz,
       SUM(zjada) FILTER (WHERE funkcja = 'KOT')      AS kot,
       SUM(zjada) FILTER (WHERE funkcja = 'MILUSIA')  AS milusia,
       SUM(zjada) FILTER (WHERE funkcja = 'DZIELCZY') AS dzielczy,
       SUM(zjada) FILTER (WHERE funkcja = 'HONOROWA') AS honorowa
FROM Bandy b
         LEFT JOIN (SELECT nr_bandy, funkcja, przydzial_myszy + COALESCE(myszy_extra, 0) AS zjada
                    FROM Kocury) k ON b.nr_bandy = k.nr_bandy
GROUP BY b.nazwa;

SELECT * FROM v_bandy_funkcje ORDER BY nazwa;


-- zad8 brak UNPIVOT -> LATERAL z lista VALUES (kazdy wiersz widoku rozwijany na 8 par)
-- a) z pominieciem NULL: 14 wierszy
SELECT v.nazwa AS "NAZWA", f.funkcja AS "FUNKCJA", f.zjada AS "ZJADA"
FROM v_bandy_funkcje v
         CROSS JOIN LATERAL (VALUES ('SZEFUNIO', v.szefunio),
                                    ('BANDZIOR', v.bandzior),
                                    ('LOWCZY', v.lowczy),
                                    ('LAPACZ', v.lapacz),
                                    ('KOT', v.kot),
                                    ('MILUSIA', v.milusia),
                                    ('DZIELCZY', v.dzielczy),
                                    ('HONOROWA', v.honorowa)) f(funkcja, zjada)
WHERE f.zjada IS NOT NULL
ORDER BY 1, 2;

-- b) z zachowaniem NULL: 40 wierszy (5 band x 8 funkcji)
SELECT v.nazwa AS "NAZWA", f.funkcja AS "FUNKCJA", f.zjada AS "ZJADA"
FROM v_bandy_funkcje v
         CROSS JOIN LATERAL (VALUES ('SZEFUNIO', v.szefunio),
                                    ('BANDZIOR', v.bandzior),
                                    ('LOWCZY', v.lowczy),
                                    ('LAPACZ', v.lapacz),
                                    ('KOT', v.kot),
                                    ('MILUSIA', v.milusia),
                                    ('DZIELCZY', v.dzielczy),
                                    ('HONOROWA', v.honorowa)) f(funkcja, zjada)
ORDER BY 1, 2;


-- zad9 widok jednotabelowy, bez agregacji / DISTINCT / GROUP BY / zlaczen -> kazdy wiersz
-- widoku to dokladnie jeden wiersz Kocury, wiec DML da sie przetlumaczyc na tabele bazowa.
-- v_bandy_funkcje: GROUP BY + SUM + LEFT JOIN - wiersz widoku to agregat wielu kotow,
-- nie ma jednoznacznego wiersza zrodlowego (UPDATE -> ERROR: cannot update view "v_bandy_funkcje",
-- DETAIL: Views containing GROUP BY are not automatically updatable.)
CREATE OR REPLACE TEMP VIEW v_szefostwo AS
SELECT *
FROM Kocury
WHERE nr_bandy = 1
WITH CHECK OPTION;

-- stan wyjsciowy
SELECT pseudo, imie, funkcja, przydzial_myszy, myszy_extra, w_stadku_od FROM v_szefostwo ORDER BY pseudo;

BEGIN;
UPDATE v_szefostwo SET przydzial_myszy = 120 WHERE pseudo = 'TYGRYS';
INSERT INTO v_szefostwo (imie, plec, pseudo, funkcja, szef, w_stadku_od, przydzial_myszy, nr_bandy)
VALUES ('FELIKS', 'D', 'FELUS', 'KOT', 'TYGRYS', DATE '2012-02-02', 45, 1);
DELETE FROM v_szefostwo WHERE pseudo = 'LOLA';
-- w trakcie transakcji
SELECT pseudo, imie, funkcja, przydzial_myszy, myszy_extra, w_stadku_od FROM v_szefostwo ORDER BY pseudo;
ROLLBACK;

-- po ROLLBACK - identycznie jak stan wyjsciowy
SELECT pseudo, imie, funkcja, przydzial_myszy, myszy_extra, w_stadku_od FROM v_szefostwo ORDER BY pseudo;

-- WITH CHECK OPTION: wyprowadzenie kota z bandy odrzucone; w PostgreSQL blad przerywa
-- transakcje - kolejne polecenia sa ignorowane, dopuszczalny tylko ROLLBACK
BEGIN;
UPDATE v_szefostwo SET nr_bandy = 2 WHERE pseudo = 'BOLEK';
-- ERROR: new row violates check option for view "v_szefostwo"
UPDATE v_szefostwo SET przydzial_myszy = 120 WHERE pseudo = 'TYGRYS';
-- ERROR: current transaction is aborted, commands ignored until end of transaction block
ROLLBACK;

-- kontynuacja po bledzie w PostgreSQL wymaga jawnego SAVEPOINT
BEGIN;
SAVEPOINT przed_przeniesieniem;
UPDATE v_szefostwo SET nr_bandy = 2 WHERE pseudo = 'BOLEK';
ROLLBACK TO SAVEPOINT przed_przeniesieniem;
UPDATE v_szefostwo SET przydzial_myszy = 120 WHERE pseudo = 'TYGRYS';
SELECT pseudo, przydzial_myszy, nr_bandy FROM v_szefostwo ORDER BY pseudo;
ROLLBACK;


-- zad10 ROLLUP(nazwa, funkcja): pary, sumy band, suma ogolna; GROUPING = 1 w wierszu podsumowania
SELECT CASE GROUPING(nazwa) WHEN 1 THEN 'CAŁE STADO' ELSE nazwa END  AS "NAZWA_BANDY",
       CASE GROUPING(funkcja) WHEN 1 THEN 'WSZYSTKIE' ELSE funkcja END AS "FUNKCJA",
       SUM(przydzial_myszy + COALESCE(myszy_extra, 0))                AS "ZJADA",
       GROUPING(nazwa)                                                AS "GR_BANDY",
       GROUPING(funkcja)                                              AS "GR_FUNKCJI"
FROM Kocury
         JOIN Bandy USING (nr_bandy)
GROUP BY ROLLUP (nazwa, funkcja)
ORDER BY 4, 1, 5, 2;


-- zad11 STRING_AGG z sortowaniem; bez kotow (ROCKERSI) agregat daje NULL -> BRAK
SELECT nazwa AS "NAZWA", COALESCE(STRING_AGG(pseudo, ', ' ORDER BY pseudo), 'BRAK') AS "SKLAD"
FROM Bandy
         LEFT JOIN Kocury USING (nr_bandy)
GROUP BY nazwa
ORDER BY 1;


-- zad12 a) NTILE(4): kwartyle rownoliczne (18 kotow -> 5, 5, 4, 4)
SELECT NTILE(4) OVER (ORDER BY przydzial_myszy + COALESCE(myszy_extra, 0) DESC, pseudo) AS "KWARTYL",
       pseudo                                                                          AS "PSEUDO",
       przydzial_myszy + COALESCE(myszy_extra, 0)                                      AS "ZJADA"
FROM Kocury
ORDER BY 1, 3 DESC, 2;

-- zad12 b) PERCENT_RANK = (rank - 1) / (n - 1) w [0, 1]; kwartyl = 1 + FLOOR(4 * pr),
-- LEAST zamyka pr = 1 w czwartym kwartylu; remisy zawsze w tym samym kwartylu
SELECT LEAST(FLOOR(4 * PERCENT_RANK() OVER (ORDER BY przydzial_myszy + COALESCE(myszy_extra, 0) DESC)) + 1,
             4)                                AS "KWARTYL",
       pseudo                                  AS "PSEUDO",
       przydzial_myszy + COALESCE(myszy_extra, 0) AS "ZJADA"
FROM Kocury
ORDER BY 1, 3 DESC, 2;


-- zad13 dwa zbiory wrogow (DISTINCT) ze znacznikiem 'T', FULL JOIN -> wrog z dowolnej grupy;
-- kolumna z USING w FULL JOIN to COALESCE obu stron
WITH m AS (SELECT DISTINCT imie_wroga, 'T' AS z_kocurami
           FROM Wrogowie_kocurow
                    JOIN Kocury USING (pseudo)
           WHERE plec = 'M'),
     d AS (SELECT DISTINCT imie_wroga, 'T' AS z_kotkami
           FROM Wrogowie_kocurow
                    JOIN Kocury USING (pseudo)
           WHERE plec = 'D')
SELECT imie_wroga AS "IMIE_WROGA", gatunek AS "GATUNEK", z_kocurami AS "Z_KOCURAMI", z_kotkami AS "Z_KOTKAMI"
FROM m
         FULL JOIN d USING (imie_wroga)
         JOIN Wrogowie USING (imie_wroga)
ORDER BY 1;

-- zad13 wrogowie wspolni obu grup - INTERSECT (usuwa tez duplikaty)
SELECT imie_wroga AS "IMIE_WROGA"
FROM Wrogowie_kocurow
         JOIN Kocury USING (pseudo)
WHERE plec = 'M'
INTERSECT
SELECT imie_wroga
FROM Wrogowie_kocurow
         JOIN Kocury USING (pseudo)
WHERE plec = 'D'
ORDER BY 1;
