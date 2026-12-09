-- zad1 dwa CTE + INTERSECT (usuwa duplikaty - LASKA ma dwoch groznych wrogow)
WITH kotki AS (SELECT pseudo FROM Kocury WHERE plec = 'D'),
     zadziorne AS (SELECT pseudo
                   FROM Wrogowie_kocurow
                            JOIN Wrogowie USING (imie_wroga)
                   WHERE stopien_wrogosci > 5)
SELECT pseudo AS "Zadziorne kotki"
FROM kotki
INTERSECT
SELECT pseudo
FROM zadziorne
ORDER BY 1 DESC;


-- zad2 rekurencyjne CTE; plec filtrowana dopiero w wyniku (ZERO jest pod KURKA),
-- SEARCH DEPTH FIRST = porzadek jak ORDER SIBLINGS BY w Oracle
WITH RECURSIVE drzewo AS (SELECT 1 AS poziom, pseudo, funkcja, nr_bandy, plec
                          FROM Kocury
                          WHERE funkcja = 'BANDZIOR'
                            AND plec = 'M'
                          UNION ALL
                          SELECT d.poziom + 1, k.pseudo, k.funkcja, k.nr_bandy, k.plec
                          FROM Kocury k
                                   JOIN drzewo d ON k.szef = d.pseudo)
                   SEARCH DEPTH FIRST BY pseudo SET porzadek
SELECT poziom AS "Poziom", pseudo AS "Pseudonim", funkcja AS "Funkcja", nr_bandy AS "Nr bandy"
FROM drzewo
WHERE plec = 'M'
ORDER BY porzadek;


-- zad3 warunek myszy_extra w obu czesciach CTE -> drzewo przycinane na kotach bez dodatku
WITH RECURSIVE drzewo AS (SELECT 0 AS poziom, pseudo, imie, szef, funkcja
                          FROM Kocury
                          WHERE szef IS NULL
                            AND myszy_extra IS NOT NULL
                          UNION ALL
                          SELECT d.poziom + 1, k.pseudo, k.imie, k.szef, k.funkcja
                          FROM Kocury k
                                   JOIN drzewo d ON k.szef = d.pseudo
                          WHERE k.myszy_extra IS NOT NULL)
                   SEARCH DEPTH FIRST BY pseudo SET porzadek
SELECT RPAD(REPEAT('===>', poziom) || poziom, 16) || imie AS "Hierarchia",
       COALESCE(szef, 'Sam sobie panem')                  AS "Pseudo szefa",
       funkcja                                            AS "Funkcja"
FROM drzewo
ORDER BY porzadek;


-- zad4 CTE: zadziorne bez podwladnych = koty z wrogami EXCEPT szefowie
-- (EXCEPT jest odporny na NULL w kolumnie szef, w przeciwienstwie do NOT IN)
WITH zagrozenie AS (SELECT pseudo FROM Wrogowie_kocurow
                    EXCEPT
                    SELECT szef FROM Kocury)
SELECT pseudo AS "Pseudonim", nazwa AS "Nazwa bandy"
FROM zagrozenie
         JOIN Kocury USING (pseudo)
         JOIN Funkcje USING (funkcja)
         JOIN Bandy USING (nr_bandy)
WHERE przydzial_myszy >= min_myszy + (max_myszy - min_myszy) / 3
ORDER BY 2, 1;
