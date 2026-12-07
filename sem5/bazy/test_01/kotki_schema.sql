--
-- PostgreSQL database dump
--

\restrict cdu2X65zdPbUGxkvU6TDmqKGetw5gIyOzEKsYXP8m5ay2OK8dyk7QLu2lWBsgBy

-- Dumped from database version 18.6
-- Dumped by pg_dump version 19.0

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: bandy; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bandy (
    nr_bandy smallint NOT NULL,
    nazwa character varying(20) CONSTRAINT ba_na_nn NOT NULL,
    teren character varying(15) CONSTRAINT ba_te_nn NOT NULL,
    szef_bandy character varying(15)
);


--
-- Name: funkcje; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.funkcje (
    funkcja character varying(10) NOT NULL,
    min_myszy smallint,
    max_myszy smallint,
    CONSTRAINT fu_maxm_ch CHECK ((max_myszy < 200)),
    CONSTRAINT fu_minm_ch CHECK ((min_myszy > 5)),
    CONSTRAINT fu_minmmaxm_ch CHECK ((max_myszy >= min_myszy))
);


--
-- Name: historia_incydentow; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.historia_incydentow (
    id_incydentu integer NOT NULL,
    pseudo character varying(15),
    imie_wroga character varying(15),
    data_incydentu date CONSTRAINT hi_data_nn NOT NULL,
    miejsce character varying(15),
    straty_myszy smallint,
    poziom_agresji smallint,
    wynik character varying(10),
    czas_trwania_min smallint,
    liczba_swiadkow smallint,
    rekonwalescencja character varying(10),
    CONSTRAINT hi_agresja_ch CHECK (((poziom_agresji >= 1) AND (poziom_agresji <= 10))),
    CONSTRAINT hi_rekonw_ch CHECK (((rekonwalescencja)::text = ANY ((ARRAY['BRAK'::character varying, 'SZYBKA'::character varying, 'DLUGA'::character varying])::text[]))),
    CONSTRAINT hi_swiadkowie_ch CHECK (((liczba_swiadkow >= 0) AND (liczba_swiadkow <= 5))),
    CONSTRAINT hi_wynik_ch CHECK (((wynik)::text = ANY ((ARRAY['KOT'::character varying, 'WROG'::character varying, 'REMIS'::character varying])::text[])))
);


--
-- Name: kocury; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.kocury (
    imie character varying(15) CONSTRAINT ko_im_nn NOT NULL,
    plec character varying(1),
    pseudo character varying(15) NOT NULL,
    funkcja character varying(10),
    szef character varying(15),
    w_stadku_od date DEFAULT CURRENT_DATE,
    przydzial_myszy smallint,
    myszy_extra smallint,
    nr_bandy smallint,
    CONSTRAINT ko_pl_ch CHECK (((plec)::text = ANY ((ARRAY['M'::character varying, 'D'::character varying])::text[])))
);


--
-- Name: myszy_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.myszy_log (
    id_myszy integer NOT NULL,
    pseudo character varying(15),
    data date,
    lowy smallint
);


--
-- Name: patrole; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.patrole (
    id_patrolu integer NOT NULL,
    data date,
    nr_bandy smallint,
    teren character varying(15),
    pseudo character varying(15) NOT NULL,
    czy_kierownik character(1),
    CONSTRAINT pa_banda_ch CHECK (((nr_bandy >= 1) AND (nr_bandy <= 4))),
    CONSTRAINT pa_kier_ch CHECK ((czy_kierownik = ANY (ARRAY['T'::bpchar, 'N'::bpchar])))
);


--
-- Name: wrogosc_historia; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.wrogosc_historia (
    imie_wroga character varying(15),
    data_od date,
    data_do date,
    stopien_wrogosci smallint,
    aktualna character(1),
    CONSTRAINT wh_akt_ch CHECK ((aktualna = ANY (ARRAY['T'::bpchar, 'N'::bpchar]))),
    CONSTRAINT wh_st_ch CHECK (((stopien_wrogosci >= 1) AND (stopien_wrogosci <= 10)))
);


--
-- Name: wrogowie; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.wrogowie (
    imie_wroga character varying(15) NOT NULL,
    stopien_wrogosci smallint,
    gatunek character varying(15),
    lapowka character varying(20),
    CONSTRAINT wr_stw_ch CHECK (((stopien_wrogosci >= 1) AND (stopien_wrogosci <= 10)))
);


--
-- Name: wrogowie_kocurow; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.wrogowie_kocurow (
    pseudo character varying(15) NOT NULL,
    imie_wroga character varying(15) NOT NULL,
    data_incydentu date CONSTRAINT wrk_dai_nn NOT NULL,
    opis_incydentu character varying(50)
);


--
-- Name: bandy ba_nrb_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bandy
    ADD CONSTRAINT ba_nrb_pk PRIMARY KEY (nr_bandy);


--
-- Name: bandy ba_te_uq; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bandy
    ADD CONSTRAINT ba_te_uq UNIQUE (teren);


--
-- Name: funkcje fu_fu_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.funkcje
    ADD CONSTRAINT fu_fu_pk PRIMARY KEY (funkcja);


--
-- Name: historia_incydentow hi_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.historia_incydentow
    ADD CONSTRAINT hi_pk PRIMARY KEY (id_incydentu);


--
-- Name: kocury ko_ps_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kocury
    ADD CONSTRAINT ko_ps_pk PRIMARY KEY (pseudo);


--
-- Name: myszy_log ml_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.myszy_log
    ADD CONSTRAINT ml_pk PRIMARY KEY (id_myszy);


--
-- Name: patrole pa_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patrole
    ADD CONSTRAINT pa_pk PRIMARY KEY (id_patrolu, pseudo);


--
-- Name: wrogowie wr_imw_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wrogowie
    ADD CONSTRAINT wr_imw_pk PRIMARY KEY (imie_wroga);


--
-- Name: wrogowie_kocurow wrk_psimw_pk; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wrogowie_kocurow
    ADD CONSTRAINT wrk_psimw_pk PRIMARY KEY (pseudo, imie_wroga);


--
-- Name: bandy ba_szb_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bandy
    ADD CONSTRAINT ba_szb_fk FOREIGN KEY (szef_bandy) REFERENCES public.kocury(pseudo) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: historia_incydentow hi_iw_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.historia_incydentow
    ADD CONSTRAINT hi_iw_fk FOREIGN KEY (imie_wroga) REFERENCES public.wrogowie(imie_wroga);


--
-- Name: historia_incydentow hi_ps_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.historia_incydentow
    ADD CONSTRAINT hi_ps_fk FOREIGN KEY (pseudo) REFERENCES public.kocury(pseudo);


--
-- Name: kocury ko_fu_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kocury
    ADD CONSTRAINT ko_fu_fk FOREIGN KEY (funkcja) REFERENCES public.funkcje(funkcja);


--
-- Name: kocury ko_nrb_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kocury
    ADD CONSTRAINT ko_nrb_fk FOREIGN KEY (nr_bandy) REFERENCES public.bandy(nr_bandy);


--
-- Name: kocury ko_sz_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kocury
    ADD CONSTRAINT ko_sz_fk FOREIGN KEY (szef) REFERENCES public.kocury(pseudo);


--
-- Name: myszy_log ml_ps_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.myszy_log
    ADD CONSTRAINT ml_ps_fk FOREIGN KEY (pseudo) REFERENCES public.kocury(pseudo);


--
-- Name: patrole pa_ps_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.patrole
    ADD CONSTRAINT pa_ps_fk FOREIGN KEY (pseudo) REFERENCES public.kocury(pseudo);


--
-- Name: wrogowie_kocurow wrk_imw_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wrogowie_kocurow
    ADD CONSTRAINT wrk_imw_fk FOREIGN KEY (imie_wroga) REFERENCES public.wrogowie(imie_wroga);


--
-- Name: wrogowie_kocurow wrk_ps_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wrogowie_kocurow
    ADD CONSTRAINT wrk_ps_fk FOREIGN KEY (pseudo) REFERENCES public.kocury(pseudo);


--
-- PostgreSQL database dump complete
--

\unrestrict cdu2X65zdPbUGxkvU6TDmqKGetw5gIyOzEKsYXP8m5ay2OK8dyk7QLu2lWBsgBy

