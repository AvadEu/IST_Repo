# Lista 5

## Założenia

- Cz. 1 (zad. 1–4) w PostgreSQL, cz. 2 (zad. 5–13) w PostgreSQL i Oracle, cz. 3 (zad. 14–16) w PostgreSQL.
- Pliki: `zad1-pg.sql` (cz. 1), `zad2-pg.sql` / `zad2-oracle.sql` (cz. 2), `zad3-pg.sql` (cz. 3).
- Całkowite spożycie = `przydzial_myszy + COALESCE(myszy_extra, 0)` (wzór z treści zad. 6), w Oracle `NVL`. W danych `przydzial_myszy` nie zawiera NULL-i.
- Remis = to samo miejsce (zgodnie z zad. 6) – dotyczy też top-2 w zad. 14.
- Widoki w PostgreSQL jako `CREATE TEMP VIEW` (na bazach kursowych mamy tylko `SELECT`), w Oracle `CREATE OR REPLACE VIEW` (na własnej bazie są uprawnienia; na koncie kursowym treść widoku trafia do `WITH`).
- Wartości interaktywne: psql `\prompt` + `:'pseudo'` / `:n` (w DataGrip wystarczy `:pseudo`), SQL*Plus `ACCEPT` + `&pseudo` / `&n`.
- Wszystkie wyniki sprawdzone na PostgreSQL 18 i Oracle 23ai – zgodne z przykładami z listy.

## Część 1

### **Zad. 1 – zadziorne kotki**
- CTE `kotki` (płeć D) i `zadziorne` (incydenty z wrogami o stopniu > 5), połączone przez `INTERSECT`.
- `INTERSECT` usuwa duplikaty – LASKA ma dwóch groźnych wrogów (KAZIO, DZIKI BILL), przy `JOIN` trzeba by dopisać `DISTINCT`.

### **Zad. 2 – kocury pod bandziorem**
- Rekurencyjne CTE: punkt startowy to bandziory płci M, krok rekurencyjny to podwładni (`k.szef = d.pseudo`).
- Płeć filtrowana dopiero w wyniku – kotki zostają w drzewie, więc ZERO (pod KURKĄ) ma poziom 3, jak w przykładzie i jak przy `START WITH` / `WHERE` w Oracle (lista 3).
- `SEARCH DEPTH FIRST BY pseudo SET porzadek` (PostgreSQL 14+) – podwładni wyświetlani zaraz pod swoim szefem, odpowiednik `ORDER SIBLINGS BY`.

### **Zad. 3 – hierarchia kotów z dodatkiem**
- Poziom od 0, wcięcie `RPAD(REPEAT('===>', poziom) || poziom, 16) || imie` – imię zawsze w tej samej kolumnie, poziom w prefiksie.
- Warunek `myszy_extra IS NOT NULL` w obu częściach CTE – drzewo przycinane na kocie bez dodatku (odpowiednik warunku w `CONNECT BY`). Filtr tylko w końcowym `WHERE` dałby tu ten sam wynik (wszyscy przełożeni kotów z dodatkiem też go mają), ale zostawiłby „sieroty”, których szef nie ma dodatku.
- Kolejność rodzeństwa wg pseudonimu: LOLA (MICKA), LYSY (BOLEK), MALA (RUDA), ZOMBI (KOREK) – zgodnie z przykładem.

### **Zad. 4 – potencjalne zagrożenie**
- To samo zadanie co lista 4 zad. 9, tu z CTE: `Wrogowie_kocurow EXCEPT szefowie`.
- `EXCEPT` jest odporny na NULL w kolumnie `szef` (TYGRYS) – `NOT IN` dałby pusty wynik.
- `NUMERIC / 3` daje ułamek (np. 23,33 dla MILUSI); w T-SQL dzielenie liczb całkowitych obcięłoby wynik.

## Część 2

### **Zad. 5 – widok statystyk band**
- `SRE_SPOZ`, `MAX_SPOZ`, `MIN_SPOZ` liczone z `przydzial_myszy` (z przykładu: SZEFOSTWO 50 / 103 / 22).
- `KOTY_Z_DOD = COUNT(myszy_extra)` – `COUNT(kolumna)` pomija NULL, więc nie potrzeba `CASE`.
- Widok bez ROCKERSÓW (złączenie wewnętrzne) – zgodnie z przykładem.
- Zapytanie o kota: `Kocury JOIN Bandy JOIN v_bandy_stat ON nazwa` (widok nie ma `nr_bandy`). Dla PLACKA: `OD 24 DO 72`.
- PostgreSQL: `TRIM_SCALE(ROUND(AVG(...), 2))` – 49.75 / 56.8 / 50 zamiast 50.0000000000000000.

### **Zad. 6 – pierwsze n miejsc**
- Miejsce = 1 + liczba **różnych** większych spożyć, więc dla n = 6 jest 7 kotów (SZYBKA i RAFA po 65 na 6. miejscu).
- a) `(SELECT COUNT(DISTINCT spożycie) ... WHERE spożycie > k.spożycie) < n`.
- b) Oracle: `ROWNUM` jest nadawany **przed** `ORDER BY`, więc najpierw tabela pochodna z posortowanymi różnymi spożyciami, dopiero na niej `ROWNUM <= n`. PostgreSQL nie ma `ROWNUM` – odpowiednik to `ORDER BY ... LIMIT n` w podzapytaniu `IN`.
- c) samozłączenie `k2.spożycie >= k1.spożycie` – `k2` obejmuje także `k1`, więc `COUNT(DISTINCT k2.spożycie)` to od razu numer miejsca; warunek w `HAVING`.
- d) `DENSE_RANK() <= n`. `RANK` dałby miejsca z przeskokami (po remisie 6, 6 następne miejsce to 8), `ROW_NUMBER` uciąłby remis.
- Wszystkie cztery warianty zwracają te same 7 kotów w obu SZBD.

### **Zad. 7 – widok V_BANDY_FUNKCJE**
- `Bandy LEFT JOIN Kocury` – pełna lista band, także ROCKERSI (wiersz z samymi NULL-ami).
- PostgreSQL: `SUM(zjada) FILTER (WHERE funkcja = '...')` – krótsza forma `SUM(CASE ...)`. Oracle: `PIVOT (SUM(zjada) FOR funkcja IN (...))`.
- Pełna lista funkcji (z HONOROWĄ) wpisana na sztywno – SQL wymaga listy kolumn znanej przy kompilacji. Kolumna HONOROWA ma same NULL-e.
- Brak dopasowania → NULL (pusta komórka), nie 0 – zgodnie z przykładem.

### **Zad. 8 – odwrócenie (UNPIVOT)**
- PostgreSQL: brak `UNPIVOT` – `CROSS JOIN LATERAL (VALUES ('SZEFUNIO', v.szefunio), ...)` rozwija każdy wiersz widoku na 8 par; NULL-e odrzuca jawne `WHERE zjada IS NOT NULL`.
- Oracle: `UNPIVOT` domyślnie `EXCLUDE NULLS`, `UNPIVOT INCLUDE NULLS` zachowuje puste komórki.
- **14 vs 40 wierszy:**
    - 40 = 5 band × 8 funkcji – pełny iloczyn kartezjański, także pary, które w danych nie występują (ROCKERSI, HONOROWA, KOT w CZARNYCH RYCERZACH...).
    - 14 = liczba par (banda, funkcja), które naprawdę występują wśród kotów – ten sam wynik co `GROUP BY nazwa, funkcja` z tabeli `Kocury`. Odwrócenie z pominięciem NULL-i przywraca dokładnie dane sprzed `PIVOT`.
    - 26 wierszy z NULL-em to puste komórki tabeli przestawnej – niosą informację „brak kota”, ale nie „0 myszy”. Wariant z NULL-ami przydaje się np. do raportu ze wszystkimi kombinacjami (wtedy `COALESCE(zjada, 0)`), wariant bez – gdy liczą się tylko istniejące fakty.

### **Zad. 9 – modyfikowalny widok V_SZEFOSTWO**
- `SELECT * FROM Kocury WHERE nr_bandy = 1 WITH CHECK OPTION`. Widok zawiera `nr_bandy`, bo `INSERT` musi podać `nr_bandy = 1` – NULL nie spełniłby warunku widoku.
- **Dlaczego modyfikowalny:** jedna tabela, bez agregacji, `DISTINCT`, `GROUP BY`, funkcji okna, operacji zbiorowych – każdy wiersz widoku to dokładnie jeden wiersz `Kocury`, więc `UPDATE` / `INSERT` / `DELETE` da się przełożyć na tabelę bazową.
- **Dlaczego `v_bandy_funkcje` nie jest:** wiersz to agregat (`SUM` po grupie kotów) z `LEFT JOIN` dwóch tabel – nie wiadomo, któremu kotu zmienić przydział, żeby suma wyniosła np. 100.
    - PostgreSQL: `cannot update view "v_bandy_funkcje" – Views containing GROUP BY are not automatically updatable`.
    - Oracle: `ORA-01733: virtual column not allowed here`.
- **Transakcja** (`BEGIN` / `SET TRANSACTION NAME 'zad9'`): UPDATE TYGRYSA → 120, INSERT FELUSA, DELETE LOLI. W trakcie: BOLEK, FELUS, MALA, TYGRYS (120) – zgodnie z przykładem. Po `ROLLBACK` widok znowu: BOLEK, LOLA, MALA, TYGRYS (103) – **identyczny ze stanem wyjściowym** (potwierdzone w obu SZBD).
- **WITH CHECK OPTION:** `UPDATE v_szefostwo SET nr_bandy = 2 WHERE pseudo = 'BOLEK'` odrzucony:
    - PostgreSQL: `new row violates check option for view "v_szefostwo"`,
    - Oracle: `ORA-01402: view WITH CHECK OPTION where-clause violation`.
- **Błąd w transakcji – różnica:**
    - PostgreSQL: błąd przerywa całą transakcję – każde kolejne polecenie kończy się `current transaction is aborted, commands ignored until end of transaction block`, jedyne wyjście to `ROLLBACK` (także `COMMIT` wykona w praktyce rollback). Dlatego test jest w osobnej transakcji. Kontynuacja jest możliwa tylko przez jawny `SAVEPOINT` + `ROLLBACK TO SAVEPOINT` (pokazane w pliku).
    - Oracle (i SQL Server): wycofywane jest tylko błędne polecenie (statement-level rollback), transakcja trwa dalej. Dlatego w Oracle test jest **wewnątrz** głównej transakcji – po ORA-01402 trzy wcześniejsze operacje zostają i wynik w trakcie transakcji jest zgodny z przykładem.

### **Zad. 10 – ROLLUP**
- `GROUP BY ROLLUP (nazwa, funkcja)` daje pary banda–funkcja, sumy band i sumę ogólną.
- `GROUPING(kolumna) = 1` w wierszu podsumowania – na jej podstawie etykiety „WSZYSTKIE” / „CAŁE STADO”. `COALESCE(nazwa, ...)` byłby zawodny, bo nie odróżnia podsumowania od NULL w danych.
- Kontrola: 247 + 333 + 247 + 322 = 1149.
- Oracle: `ORDER BY GROUPING(nazwa), nazwa, GROUPING(funkcja), funkcja` → `ORA-00934` – alias `"FUNKCJA"` (wyrażenie z `GROUPING`) przesłania kolumnę `funkcja`, więc powstaje zagnieżdżony agregat (ten sam mechanizm co lista 4 zad. 12). Rozwiązanie: `ORDER BY 4, 1, 5, 2` (GR_BANDY, nazwa, GR_FUNKCJI, funkcja) – działa w obu SZBD.

### **Zad. 11 – skład band**
- PostgreSQL: `STRING_AGG(pseudo, ', ' ORDER BY pseudo)`, Oracle: `LISTAGG(pseudo, ', ') WITHIN GROUP (ORDER BY pseudo)`.
- `Bandy LEFT JOIN Kocury` – dla ROCKERSÓW agregat dostaje same NULL-e i zwraca NULL, który `COALESCE` / `NVL` zamienia na „BRAK”.

### **Zad. 12 – kwartyle**
- a) `NTILE(4)` – dzieli **wiersze** na 4 możliwie równe grupy: 18 kotów → 5, 5, 4, 4. Wynik zgodny z przykładem. Drugi klucz `pseudo` ustala kolejność remisów.
- b) `PERCENT_RANK()` = (rank − 1) / (n − 1) ∈ [0, 1], kwartyl = `1 + FLOOR(4 · pr)`, `LEAST(..., 4)` dla pr = 1.
- **Porównanie:**
    - jedyna różnica: RURA (56, rank 10, pr = 9/17 ≈ 0,53) – w NTILE kwartyl 2, w PERCENT_RANK kwartyl 3. Grupy: NTILE 5 / 5 / 4 / 4, PERCENT_RANK 5 / 4 / 5 / 4.
    - NTILE patrzy na **liczbę wierszy** – grupy równoliczne, ale remis na granicy może trafić do dwóch kwartyli (zależnie od kolejności wierszy); tu granice wypadły między różnymi wartościami.
    - PERCENT_RANK patrzy na **pozycję wartości** – remisy zawsze w tym samym kwartylu, wynik nie zależy od drugiego klucza sortowania, ale grupy mogą być nierówne.

### **Zad. 13 – wrogowie kocurów i kotek**
- Dwa CTE ze znacznikiem `'T'` (`DISTINCT` – DZIKI BILL ma trzech kocurów), `m FULL JOIN d USING (imie_wroga)` – wróg z dowolnej grupy, brak w drugiej → NULL (pusta komórka).
- Kolumna z `USING` w `FULL JOIN` to `COALESCE` obu stron, więc potem zwykłe `JOIN Wrogowie USING (imie_wroga)` po gatunek.
- Znacznik w CTE zamiast `CASE WHEN m.imie_wroga IS NOT NULL` – w Oracle kolumny z `USING` nie wolno kwalifikować (ORA-25154).
- Wrogowie wspólni: `INTERSECT` dwóch zbiorów → CHYTRUSEK, DZIKI BILL, KAZIO, SWAWOLNY DYZIO.
- Krótsza alternatywa: jedno złączenie i `MAX(CASE plec WHEN 'M' THEN 'T' END)` z `GROUP BY` – wersja z `FULL JOIN` lepiej oddaje treść („albo wśród kocurów, albo wśród kotek”).

## Część 3

### **Zad. 14 – top-2 w półroczach**
- Półrocze wstąpienia = `CEIL(EXTRACT(MONTH FROM w_stadku_od) / 6)` – 1 (I–VI) lub 2 (VII–XII), niezależnie od roku.
    - Wariant „półrocze konkretnego roku” (np. 2006/2) testowany i odrzucony: prawie każde półrocze ma 1–2 koty, więc top-2 zwracał 17 z 18 kotów – zapytanie niczego nie wybierało.
- a) podzapytanie skorelowane: kot jest w top-2, gdy mniej niż 2 koty z jego półrocza zjadają więcej.
- b) CTE + `RANK() OVER (PARTITION BY półrocze ORDER BY zjada DESC) <= 2`.
- Oba sposoby liczą miejsca tak samo (remis = to samo miejsce): półrocze 1 – TYGRYS 136, ZOMBI 88; półrocze 2 – LYSY 93, LOLA 72.

### **Zad. 15 – suma narastająca**
- `SUM(...) OVER (PARTITION BY nazwa, kwartał ORDER BY w_stadku_od)` – suma zeruje się przy każdej zmianie bandy i kwartału.
- Kwartał = `EXTRACT(QUARTER ...)` (1–4), niezależnie od roku – z tego samego powodu co w zad. 14; np. BIALI LOWCY, kwartał 1: 88 → 149 → 192. Wariant z rokiem: `DATE_TRUNC('quarter', w_stadku_od)` w `PARTITION BY`.
- Domyślna ramka przy `ORDER BY` to `RANGE UNBOUNDED PRECEDING` – koty z tą samą datą dostałyby tę samą sumę (oba „już są” w stadzie); `ROWS` rozdzieliłoby je w przypadkowej kolejności.

### **Zad. 16 – średnia krocząca 365 dni**
- `AVG(...) OVER (PARTITION BY funkcja ORDER BY w_stadku_od RANGE BETWEEN INTERVAL '365 days' PRECEDING AND CURRENT ROW)` – ramka wyznaczana **wartością daty**, nie liczbą wierszy.
- Np. KOT: ZERO (2010-03-01) 43; UCHO (2011-01-01) – ZERO w oknie → 41,5; MALY (2011-05-15) – ZERO już poza oknem → 40.
- Wariant bez ramki `RANGE` (SQL Server jej nie ma) – podzapytanie skorelowane `BETWEEN data - 365 AND data`; wynik identyczny.
- `ROWS BETWEEN n PRECEDING` byłby błędny – koty wstępują nieregularnie, więc „n poprzednich” to nie „ostatni rok”.

## Różnice PostgreSQL / Oracle

| | PostgreSQL | Oracle |
|---|---|---|
| widok bez uprawnień | `CREATE TEMP VIEW` | brak – treść widoku w `WITH` |
| wartość z klawiatury | `\prompt` + `:'x'` | `ACCEPT` + `&x` |
| pierwsze n wierszy | `LIMIT n` | `ROWNUM` (przed `ORDER BY`) |
| tabela przestawna | `SUM(...) FILTER (WHERE ...)` | `PIVOT` |
| odwrócenie | `LATERAL (VALUES ...)` | `UNPIVOT [INCLUDE NULLS]` |
| lista w kolumnie | `STRING_AGG(x, ', ' ORDER BY x)` | `LISTAGG(x, ', ') WITHIN GROUP (ORDER BY x)` |
| hierarchia | `WITH RECURSIVE` + `SEARCH DEPTH FIRST` | `CONNECT BY` + `ORDER SIBLINGS BY` |
| błąd w transakcji | przerywa całą transakcję | wycofuje tylko polecenie |
| alias w `ORDER BY` | nie przesłania kolumny w wyrażeniu | przesłania (ORA-00934 w zad. 10) |

## Istotne obserwacje

- Ranking z remisami: `DENSE_RANK` (bez przeskoków), `RANK` (z przeskokami) i `ROW_NUMBER` (bez remisów) dają różne „top-n” – ten sam wybór pojawia się w zad. 6, 12 i 14.
- `ROWNUM` nadawany jest przed sortowaniem – bez tabeli pochodnej top-n byłby losowy.
- NULL w tabeli przestawnej to „brak danych”, nie „0” – `UNPIVOT` / `LATERAL` z pominięciem NULL-i odtwarza dokładnie dane źródłowe (14 wierszy).
- Widok modyfikowalny wymaga relacji 1:1 z wierszami tabeli bazowej; `WITH CHECK OPTION` blokuje zmiany, po których wiersz wypadłby z widoku.
- Model błędów transakcji w PostgreSQL (wszystko albo nic do `ROLLBACK`) wymaga `SAVEPOINT`, jeżeli po błędzie trzeba kontynuować.
- Ramka `RANGE` z interwałem liczy okno czasowe, `ROWS` – okno wierszy; przy nieregularnych datach to nie to samo.

## Podsumowanie

Lista wracała do znanych zadań (hierarchie, top-n, tabele przestawne), ale rozwiązywanych nowymi narzędziami: CTE (także rekurencyjnymi), widokami, `ROLLUP`, agregacją napisów i funkcjami analitycznymi z ramkami.
Najwięcej uwagi wymagały semantyka remisów (zad. 6, 12, 14), obsługa NULL przy przestawianiu danych (zad. 7–8) oraz różnice w zachowaniu transakcji po błędzie (zad. 9).
PostgreSQL nadrabia brak `PIVOT` / `UNPIVOT` / `ROWNUM` klauzulami `FILTER`, `LATERAL` i `LIMIT`, a Oracle wymagał obejścia przesłaniania kolumny przez alias. Wszystkie wyniki z przykładami zgadzają się w obu SZBD.
