-- zad14 polrocze wstapienia = 1 (I-VI) lub 2 (VII-XII), niezaleznie od roku; remis = to samo miejsce
-- a) podzapytanie skorelowane: miejsce = 1 + liczba kotow z tego polrocza zjadajacych wiecej
SELECT CEIL(EXTRACT(MONTH FROM w_stadku_od) / 6) AS "POLROCZE",
       pseudo                                    AS "PSEUDO",
       przydzial_myszy + COALESCE(myszy_extra, 0) AS "ZJADA"
FROM Kocury k
WHERE (SELECT COUNT(*)
       FROM Kocury p
       WHERE CEIL(EXTRACT(MONTH FROM p.w_stadku_od) / 6) = CEIL(EXTRACT(MONTH FROM k.w_stadku_od) / 6)
         AND p.przydzial_myszy + COALESCE(p.myszy_extra, 0) > k.przydzial_myszy + COALESCE(k.myszy_extra, 0)) < 2
ORDER BY 1, 3 DESC, 2;

-- zad14 b) CTE + RANK() OVER (PARTITION BY polrocze) - ten sam sposob liczenia miejsc co a)
WITH ranking AS (SELECT CEIL(EXTRACT(MONTH FROM w_stadku_od) / 6) AS polrocze,
                        pseudo,
                        przydzial_myszy + COALESCE(myszy_extra, 0) AS zjada,
                        RANK() OVER (PARTITION BY CEIL(EXTRACT(MONTH FROM w_stadku_od) / 6)
                            ORDER BY przydzial_myszy + COALESCE(myszy_extra, 0) DESC) AS miejsce
                 FROM Kocury)
SELECT polrocze AS "POLROCZE", pseudo AS "PSEUDO", zjada AS "ZJADA"
FROM ranking
WHERE miejsce <= 2
ORDER BY 1, 3 DESC, 2;


-- zad15 suma narastajaca w ramach banda + kwartal wstapienia (1-4, niezaleznie od roku), wg daty;
-- domyslna ramka RANGE UNBOUNDED PRECEDING - koty z ta sama data dostalyby te sama sume
-- (wariant "kwartal konkretnego roku": DATE_TRUNC('quarter', w_stadku_od) w PARTITION BY)
SELECT nazwa                                      AS "NAZWA",
       EXTRACT(QUARTER FROM w_stadku_od)          AS "KWARTAL",
       w_stadku_od                                AS "W_STADKU_OD",
       pseudo                                     AS "PSEUDO",
       przydzial_myszy + COALESCE(myszy_extra, 0) AS "ZJADA",
       SUM(przydzial_myszy + COALESCE(myszy_extra, 0))
       OVER (PARTITION BY nazwa, EXTRACT(QUARTER FROM w_stadku_od) ORDER BY w_stadku_od) AS "NARASTAJACO"
FROM Kocury
         JOIN Bandy USING (nr_bandy)
ORDER BY 1, 2, 3;


-- zad16 srednia kroczaca: ramka RANGE z przesunieciem czasowym - koty danej funkcji,
-- ktore wstapily w ciagu 365 dni przed biezacym (wlacznie z nim)
SELECT funkcja                                    AS "FUNKCJA",
       w_stadku_od                                AS "W_STADKU_OD",
       pseudo                                     AS "PSEUDO",
       przydzial_myszy + COALESCE(myszy_extra, 0) AS "ZJADA",
       ROUND(AVG(przydzial_myszy + COALESCE(myszy_extra, 0))
             OVER (PARTITION BY funkcja ORDER BY w_stadku_od
                 RANGE BETWEEN INTERVAL '365 days' PRECEDING AND CURRENT ROW), 2) AS "SREDNIA_365"
FROM Kocury
ORDER BY 1, 2;

-- zad16 wariant bez ramki RANGE (np. SQL Server) - podzapytanie skorelowane, ten sam wynik
SELECT funkcja                                    AS "FUNKCJA",
       w_stadku_od                                AS "W_STADKU_OD",
       pseudo                                     AS "PSEUDO",
       przydzial_myszy + COALESCE(myszy_extra, 0) AS "ZJADA",
       (SELECT ROUND(AVG(przydzial_myszy + COALESCE(myszy_extra, 0)), 2)
        FROM Kocury p
        WHERE p.funkcja = k.funkcja
          AND p.w_stadku_od BETWEEN k.w_stadku_od - 365 AND k.w_stadku_od) AS "SREDNIA_365"
FROM Kocury k
ORDER BY 1, 2;
