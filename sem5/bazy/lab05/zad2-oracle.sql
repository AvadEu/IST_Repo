-- zad5 pelna skladnia CREATE VIEW (na kontach kursowych brak uprawnien - wtedy tresc widoku
-- jako zapytanie SELECT / klauzula WITH v_bandy_stat AS (...) przed zapytaniem o kota)
CREATE OR REPLACE VIEW v_bandy_stat AS
SELECT nazwa                         AS nazwa_bandy,
       ROUND(AVG(przydzial_myszy), 2) AS sre_spoz,
       MAX(przydzial_myszy)          AS max_spoz,
       MIN(przydzial_myszy)          AS min_spoz,
       COUNT(*)                      AS koty,
       COUNT(myszy_extra)            AS koty_z_dod
FROM Kocury
         JOIN Bandy USING (nr_bandy)
GROUP BY nazwa;

SELECT * FROM v_bandy_stat;

ACCEPT pseudo PROMPT 'Podaj pseudonim: '
SELECT k.pseudo                                  AS "PSEUDONIM",
       k.imie                                    AS "IMIE",
       k.funkcja                                 AS "FUNKCJA",
       k.przydzial_myszy                         AS "ZJADA",
       'OD ' || v.min_spoz || ' DO ' || v.max_spoz AS "GRANICE SPOZYCIA",
       k.w_stadku_od                             AS "LOWI OD"
FROM Kocury k
         JOIN Bandy b ON k.nr_bandy = b.nr_bandy
         JOIN v_bandy_stat v ON b.nazwa = v.nazwa_bandy
WHERE k.pseudo = '&pseudo';


-- zad6 pierwsze n miejsc; miejsce = 1 + liczba ROZNYCH wiekszych spozyc (remis = to samo miejsce)
ACCEPT n NUMBER PROMPT 'Prosze podac wartosc dla n: '

-- zad6 a) podzapytanie skorelowane
SELECT pseudo AS "PSEUDO", przydzial_myszy + NVL(myszy_extra, 0) AS "ZJADA"
FROM Kocury k
WHERE (SELECT COUNT(DISTINCT przydzial_myszy + NVL(myszy_extra, 0))
       FROM Kocury
       WHERE przydzial_myszy + NVL(myszy_extra, 0) > k.przydzial_myszy + NVL(k.myszy_extra, 0)) < &n
ORDER BY 2 DESC;

-- zad6 b) ROWNUM nadawany przed ORDER BY -> najpierw posortowana tabela pochodna roznych spozyc
SELECT pseudo AS "PSEUDO", przydzial_myszy + NVL(myszy_extra, 0) AS "ZJADA"
FROM Kocury
WHERE przydzial_myszy + NVL(myszy_extra, 0) IN (SELECT zjada
                                                FROM (SELECT DISTINCT przydzial_myszy + NVL(myszy_extra, 0) AS zjada
                                                      FROM Kocury
                                                      ORDER BY 1 DESC)
                                                WHERE ROWNUM <= &n)
ORDER BY 2 DESC;

-- zad6 c) samozlaczenie: miejsce = liczba roznych spozyc >= wlasnego (k2 obejmuje takze k1)
SELECT k1.pseudo AS "PSEUDO", k1.przydzial_myszy + NVL(k1.myszy_extra, 0) AS "ZJADA"
FROM Kocury k1
         JOIN Kocury k2 ON k2.przydzial_myszy + NVL(k2.myszy_extra, 0) >=
                           k1.przydzial_myszy + NVL(k1.myszy_extra, 0)
GROUP BY k1.pseudo, k1.przydzial_myszy + NVL(k1.myszy_extra, 0)
HAVING COUNT(DISTINCT k2.przydzial_myszy + NVL(k2.myszy_extra, 0)) <= &n
ORDER BY 2 DESC;

-- zad6 d) funkcja analityczna DENSE_RANK (RANK liczylby miejsca z przeskokami)
SELECT pseudo AS "PSEUDO", zjada AS "ZJADA"
FROM (SELECT pseudo,
             przydzial_myszy + NVL(myszy_extra, 0)                                   AS zjada,
             DENSE_RANK() OVER (ORDER BY przydzial_myszy + NVL(myszy_extra, 0) DESC) AS miejsce
      FROM Kocury)
WHERE miejsce <= &n
ORDER BY 2 DESC;


-- zad7 PIVOT; Bandy LEFT JOIN Kocury -> takze ROCKERSI (funkcja NULL nie trafia do zadnej kolumny)
-- lista funkcji wpisana na sztywno - PIVOT wymaga stalej listy wartosci w IN
CREATE OR REPLACE VIEW v_bandy_funkcje AS
SELECT *
FROM (SELECT b.nazwa, k.funkcja, k.przydzial_myszy + NVL(k.myszy_extra, 0) AS zjada
      FROM Bandy b
               LEFT JOIN Kocury k ON b.nr_bandy = k.nr_bandy)
    PIVOT (SUM(zjada) FOR funkcja IN ('SZEFUNIO' AS szefunio, 'BANDZIOR' AS bandzior, 'LOWCZY' AS lowczy,
                                     'LAPACZ' AS lapacz, 'KOT' AS kot, 'MILUSIA' AS milusia,
                                     'DZIELCZY' AS dzielczy, 'HONOROWA' AS honorowa));

SELECT * FROM v_bandy_funkcje ORDER BY nazwa;


-- zad8 a) UNPIVOT domyslnie EXCLUDE NULLS: 14 wierszy
SELECT nazwa AS "NAZWA", funkcja AS "FUNKCJA", zjada AS "ZJADA"
FROM v_bandy_funkcje
    UNPIVOT (zjada FOR funkcja IN (szefunio AS 'SZEFUNIO', bandzior AS 'BANDZIOR', lowczy AS 'LOWCZY',
                                   lapacz AS 'LAPACZ', kot AS 'KOT', milusia AS 'MILUSIA',
                                   dzielczy AS 'DZIELCZY', honorowa AS 'HONOROWA'))
ORDER BY 1, 2;

-- zad8 b) INCLUDE NULLS: 40 wierszy (5 band x 8 funkcji)
SELECT nazwa AS "NAZWA", funkcja AS "FUNKCJA", zjada AS "ZJADA"
FROM v_bandy_funkcje
    UNPIVOT INCLUDE NULLS (zjada FOR funkcja IN (szefunio AS 'SZEFUNIO', bandzior AS 'BANDZIOR', lowczy AS 'LOWCZY',
                                                 lapacz AS 'LAPACZ', kot AS 'KOT', milusia AS 'MILUSIA',
                                                 dzielczy AS 'DZIELCZY', honorowa AS 'HONOROWA'))
ORDER BY 1, 2;


-- zad9 widok jednotabelowy bez agregacji / DISTINCT / GROUP BY -> kazdy wiersz widoku to
-- dokladnie jeden wiersz Kocury (key-preserved), DML przekladany na tabele bazowa.
-- v_bandy_funkcje: PIVOT (= GROUP BY + SUM) + LEFT JOIN - wiersz widoku to agregat wielu kotow
-- (UPDATE -> ORA-01733: virtual column not allowed here - kolumna to wynik SUM)
CREATE OR REPLACE VIEW v_szefostwo AS
SELECT *
FROM Kocury
WHERE nr_bandy = 1
WITH CHECK OPTION;

-- stan wyjsciowy
SELECT pseudo, imie, funkcja, przydzial_myszy, myszy_extra, w_stadku_od FROM v_szefostwo ORDER BY pseudo;

SET TRANSACTION NAME 'zad9';
UPDATE v_szefostwo SET przydzial_myszy = 120 WHERE pseudo = 'TYGRYS';
INSERT INTO v_szefostwo (imie, plec, pseudo, funkcja, szef, w_stadku_od, przydzial_myszy, nr_bandy)
VALUES ('FELIKS', 'D', 'FELUS', 'KOT', 'TYGRYS', DATE '2012-02-02', 45, 1);
DELETE FROM v_szefostwo WHERE pseudo = 'LOLA';
-- WITH CHECK OPTION: ORA-01402 - wycofane tylko to polecenie, transakcja trwa dalej
UPDATE v_szefostwo SET nr_bandy = 2 WHERE pseudo = 'BOLEK';
-- w trakcie transakcji: trzy wczesniejsze operacje zachowane
SELECT pseudo, imie, funkcja, przydzial_myszy, myszy_extra, w_stadku_od FROM v_szefostwo ORDER BY pseudo;
ROLLBACK;

-- po ROLLBACK - identycznie jak stan wyjsciowy
SELECT pseudo, imie, funkcja, przydzial_myszy, myszy_extra, w_stadku_od FROM v_szefostwo ORDER BY pseudo;


-- zad10 ROLLUP(nazwa, funkcja): pary, sumy band, suma ogolna; GROUPING = 1 w wierszu podsumowania
SELECT DECODE(GROUPING(nazwa), 1, 'CAŁE STADO', nazwa)  AS "NAZWA_BANDY",
       DECODE(GROUPING(funkcja), 1, 'WSZYSTKIE', funkcja) AS "FUNKCJA",
       SUM(przydzial_myszy + NVL(myszy_extra, 0))        AS "ZJADA",
       GROUPING(nazwa)                                   AS "GR_BANDY",
       GROUPING(funkcja)                                 AS "GR_FUNKCJI"
FROM Kocury
         JOIN Bandy USING (nr_bandy)
GROUP BY ROLLUP (nazwa, funkcja)
ORDER BY 4, 1, 5, 2;


-- zad11 LISTAGG ... WITHIN GROUP; bez kotow (ROCKERSI) agregat daje NULL -> BRAK
SELECT nazwa AS "NAZWA", NVL(LISTAGG(pseudo, ', ') WITHIN GROUP (ORDER BY pseudo), 'BRAK') AS "SKLAD"
FROM Bandy
         LEFT JOIN Kocury USING (nr_bandy)
GROUP BY nazwa
ORDER BY 1;


-- zad12 a) NTILE(4): kwartyle rownoliczne (18 kotow -> 5, 5, 4, 4)
SELECT NTILE(4) OVER (ORDER BY przydzial_myszy + NVL(myszy_extra, 0) DESC, pseudo) AS "KWARTYL",
       pseudo                                                                     AS "PSEUDO",
       przydzial_myszy + NVL(myszy_extra, 0)                                      AS "ZJADA"
FROM Kocury
ORDER BY 1, 3 DESC, 2;

-- zad12 b) PERCENT_RANK = (rank - 1) / (n - 1) w [0, 1]; kwartyl = 1 + FLOOR(4 * pr),
-- LEAST zamyka pr = 1 w czwartym kwartylu; remisy zawsze w tym samym kwartylu
SELECT LEAST(FLOOR(4 * PERCENT_RANK() OVER (ORDER BY przydzial_myszy + NVL(myszy_extra, 0) DESC)) + 1,
             4)                           AS "KWARTYL",
       pseudo                             AS "PSEUDO",
       przydzial_myszy + NVL(myszy_extra, 0) AS "ZJADA"
FROM Kocury
ORDER BY 1, 3 DESC, 2;


-- zad13 dwa zbiory wrogow (DISTINCT) ze znacznikiem 'T', FULL JOIN -> wrog z dowolnej grupy;
-- znacznik zamiast m.imie_wroga IS NOT NULL - kolumny z USING nie wolno kwalifikowac (ORA-25154)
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
