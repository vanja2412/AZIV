# AZIV
Fajlovi za projekat iz Alata za Izvestavanje i Vizuelizaciju 2026/27 (FON-izborni predmet, 4. godina)

Projekat ima dve kontrolne tačke, svaka na drugom skupu podataka:
| **KT1** | Chinook (prodaja muzike) | SQL Server 2025, SSMS, Report Builder | 10 SQL zahteva (analitičke funkcije) i 4 izveštaja |
| **KT2** | „Obruč“ (regionalna košarkaška liga) | Power BI Desktop, Python (Jupyter) | Model podataka, 3 kontrolne table, DAX mere, parametar, analize u Pythonu, uvidi i preporuke |

# KT1 – Chinook

**Cilj:** primena SQL analitičkih funkcija i izrada izveštaja nad bazom Chinook (prodaja muzike: pesme, albumi, izvođači, računi, kupci).

**Okruženje:** SQL Server 2025 (lokalna instanca), SQL Server Management Studio, Microsoft Report Builder.
**Priprema:** baza Chinook je učitana u SSMS, a svi upiti su u jednom fajlu KT1_SQL.sql. 
Baza je preuzeta sa Kaggle stranice: https://www.kaggle.com/datasets/jacopoferretti/chinook-music-database

## SQL upiti
| # | Zahtev | Tema upita |
|---|---|---|
| 1 | Prvih N torki | 10 najprodavanijih pesama |
| 2 | Različiti tipovi spajanja | Prihod po žanru; pesme koje nikad nisu prodate |
| 3 | Filtriranje pojedinačnih i agregiranih vrednosti | Računi iz 2024. za kupce iz SAD ili Kanade; zbir, broj i prosek računa po državi |
| 4 | Distributivna i algebarska funkcija | Zbir i prosek računa po državi |
| 5 | Dve holističke funkcije | Medijana računa po državi; modus (najčešći iznos računa) |
| 6 | Grupisanje po hijerarhiji | Prihod po godini, kvartalu i mesecu sa međuzbirovima |
| 7 | Window funkcije | Rang i procentualni udeo države u ukupnom prihodu |
| 8 | Window sa ograničenim okvirom | Pokretni prosek i zbir za tekući i dva prethodna meseca |
| 9 | PIVOT | Prihod po državama (kolone = godine); prikazano pre i posle |
| 10 | Pogled i materijalizacija | `CREATE VIEW` nad kompleksnijim upitom + `SELECT INTO`|

## Izveštaji (Report Builder)
| Vrsta | Šta prikazuje	|	Izvoz |
|---|---|---|
| Tabelarni (tabular) | Izvestaj1_Tabular.rdl | KT1_Izvestaj1_Tabular.pdf |
| Master–detail |Izvestaj2_master-detail.rdl | Izvestaj2_master-detail.csv |
| Matrični | Izvestaj3_Matrica.rdl | Izvestaj3_Matrica.pdf |
| Parametarski | Izvestaj4_Parametarski.rdl |

# KT2 – „Obruč“ (Power BI + Python)

## 1. Poslovni problem
„Obruč“ je izmišljena regionalna košarkaška liga (16 klubova, 6 zemalja). Podaci obuhvataju period od 1. 1. 2023. do 31. 12. 2025. Uprava lige uočava da su neke hale sve punije, a neke sve praznije, a klubovi tvrde da plan prihoda nije realan.

**Izabrani aspekt (A): prihod od ulaznica i posećenost**, uz dodatnu stranicu o igračima. Forma kluba  je uključena kao hipoteza koja se proverava u Pythonu.

**Pitanja koja analiza postavlja:** gde se posećenost menja i zašto; koliko je plan prihoda realan; kolika je neiskorišćena vrednost hala; da li forma, zvezde i termin objašnjavaju publiku.

## 2. Skup podataka
(skup podataka je materijal koji nam je bio obezbedhen na predmetu)
10 tabela (broj redova): `dim_date` 1.096, `dim_club` 16, `dim_arena` 17, `dim_player` 292, `dim_action_type` 12, `dim_referee` 22, `fact_game` 752, `fact_action` 273.440, `fact_player_game` 19.310, `fact_ticket_plan` 380.

## 3. Priprema podataka (Power Query)

Podaci nisu savršeno čisti. Pronađeni problemi i rešenja:
| `fact_game` | 5 dupliranih utakmica (752 → 747 jedinstvenih `game_id`) | `Remove Duplicates` po `game_id` |
| `fact_game` | Nedosledan unos faze: „REGULARNI DEO“ i „Regularni deo“ | zamena teksta |
| `fact_game` | 3 utakmice sa posećenošću 0 (prihod 1 €), 2 bez podatka o posećenosti | kolone `attendance_clean` i `revenue_flag` (prazno umesto 0) |
| `fact_game` | 9 utakmica sa nerealnim prihodom po gledaocu (6 puta 18–31× iznad norme kluba, 3 puta 0,03–0,06×) | `ticket_revenue_clean` = prazno za izdvojene redove |
| `dim_player` | „HRVATSKA“ umesto „Hrvatska“; 1 igrač bez visine | ispravka teksta; visina ostaje prazna |
| `dim_date` | kolona `date` pogrešno prepoznata kao broj | tip Date; nova kolona `league_season` (sezona 1.10.–30.5.) |

**Efekat čišćenja:** sirovi zbir prihoda (29,64 M€) je precenjen oko **21%** u odnosu na očišćeni (24,52 M€), a 12 neupotrebljivih redova čini oko 5,1 M€.

Dodate kolone: `is_regular_season`, `rev_per_attendee`, `revenue_flag`, `attendance_clean`, `ticket_revenue_clean`, `age_group` (+ `age_group_sort`), `league_season`.

## 4. Model podataka

Zvezdasta šema: dimenzije (`dim_date`, `dim_club`, `dim_arena`, `dim_player`, `dim_action_type`, `dim_referee`) i činjenice (`fact_game`, `fact_action`, `fact_player_game`, `fact_ticket_plan`). Sve veze su „više prema jedan“, u jednom smeru; `dim_date` je označena kao tabela datuma.

- **Aktivne veze:** `fact_game` → datum, domaćin, hala, sudija; `fact_action` i `fact_player_game` → datum, klub, igrač (+ vrsta akcije); `fact_ticket_plan` → mesec, klub.
- **Neaktivne veze** (za `USERELATIONSHIP`): gost u `fact_game`, i `game_id` u `fact_action` i `fact_player_game`. Samo jedna veza ka klubu može biti aktivna, pa je gost neaktivan.
- **Hijerarhije:** klub (država → region → grad → klub), datum (godina → kvartal → mesec → dan), igrač (grupa pozicija → pozicija → igrač), vrsta akcije (kategorija → grupa → tip), hala (država → region → grad → hala), utakmica (sezona → faza → kolo).
- **Sortiranje po koloni:** `month_name` po `month_num`, `day_name` po `day_of_week_num`, `age_group` po `age_group_sort`.

## 5. KPI i obrazloženje

| KPI | Definicija | Zašto |
|---|---|---|
| Popunjenost hale (%) | gledaoci ÷ kapacitet hale | poredivo između velikih i malih klubova, za razliku od broja gledalaca |
| Prihod od ulaznica | zbir očišćenog prihoda | glavni finansijski rezultat |
| Prosečna posećenost | prosek gledalaca po utakmici | veličina publike |
| Prihod po gledaocu | prihod ÷ gledaoci (samo validne utakmice) | razdvaja uticaj cene od uticaja broja gledalaca |
| Ostvarenje plana (%) | ostvareni prihod regularnog dela ÷ planirani | proverava tvrdnju klubova da plan nije realan |
| Potencijal do cilja (€) | nedostajući gledaoci do ciljne popunjenosti × prihod po gledaocu | koliko vredi popuniti hale |
| Poeni po minutu, TS % | efikasnost igrača, prava efikasnost šuta | poredi igrače sa različitim minutima |

## 6. Kontrolne table (3 stranice, ukupno više od 9 vizuelizacija)

| Stranica | Namena i publika [uskladi sa tekstom na stranici] | Sadržaj |
|---|---|---|
| **1. Pregled lige** | brz pregled stanja za upravu lige | kartice sa KPI, slajser sezone, linijski grafikon popunjenosti kroz sezone, stubići ostvarenja plana po klubu |
| **2. Hale i klubovi** | poređenje klubova i hala, potencijal za rast; uprava i direktori klubova | matrica klub × sezona (popunjenost), mapa hala, popunjenost po državama, prihod po gledaocu, tabela potencijala, slajder za ciljnu popunjenost |
| **3. Igrači** | efikasnost igrača i uloge; treneri i skauti | kartice, scatter minuti × poeni po minutu, poeni po poziciji (drill-down), efikasnost po starosnim grupama, tabela najefikasnijih igrača |

**Interaktivnost:** međusobno filtriranje vizuelizacija, vremenski filter (slajser sezone), drill-down po više dimenzija (država → region → grad → klub; grupa pozicija → pozicija; sezona → mesec), sinhronizovani slajseri.

**DAX mere (tabela `_Mere`):** `Utakmice`, `Prihod`, `Prosecna posecenost`, `Popunjenost %`, `Prihod po gledaocu`, `Planirani prihod`, `Ostvareni prihod (regularni deo)`, `Ostvarenje plana %`, `Odstupanje od plana`, `Prosecan kapacitet`, `Potencijal do cilja (EUR)`; za igrače `Poeni po utakmici`, `Poeni po minutu`, `Prosecni minuti`, `TS %`.

**Parametar:** „Ciljna popunjenost“ (30–90%, korak 5, podrazumevano 60%) pokreće meru `Potencijal do cilja (EUR)`.

## 7. Analize u Pythonu

Sveska `VD.ipynb` čita tabele iz `kosarka/podaci/*.csv`. Svaki prikaz prati kratko tumačenje.

1. **Nepouzdani prihodi:** za svaku utakmicu računa se prihod po gledaocu u odnosu na medijanu svog kluba. Odnos iznad 10 ili ispod 0,1 označava sumnjive utakmice: **14** (6 sa ekstremno visokim prihodom, 3 sa ekstremno niskim, 3 sa nula gledalaca, 2 bez podatka). Prikaz: prihod vs posećenost (log skala).
2. **Trend popunjenosti po klubu:** samo četiri kluba se izdvajaju: **Bura (≈ −14 p.p. po sezoni)** i **Maestral (≈ −13)** gube publiku, **Morača (≈ +13)** i **Rumija (≈ +9)** je dobijaju. Ostalih 12 klubova je stabilno (promene do ±2 p.p.).
3. **Hipoteza: da li forma domaćina utiče na posećenost?** (forma = udeo pobeda u poslednjih 5 utakmica pre posmatrane). Prosta korelacija r = −0,085 (p = 0,026) nestaje u regresiji koja kontroliše klub i njegov trend: koeficijent −0,71 p.p., p = 0,65, 95% interval [−3,78; 2,36]. **Nema dokaza da forma utiče na posećenost.**
4. **Korelacione matrice:** sirova (jake veze popunjenosti sa cenom, prosekom poena i formom, 0,54–0,68) i ona unutar kluba (gde veze padaju na 0,01–0,12, osim cene, 0,22, koja je delimično matematička posledica). Zaključak: jaki klubovi su puniji, ali razlozi promena nisu u formi, ofanzivnosti, praznicima ni terminu.

## 8. Uvidi i predlozi odluka

| Nalaz | Predlog |
|---|---|
| Sirovi prihod je precenjen oko 21% zbog 12 nepouzdanih unosa | uvesti kontrolu unosa prihoda (npr. raspon cene po gledaocu) pre izveštavanja |
| Pad publike je **lokalan** (Split, Zadar); liga u celini blago opada (oko −2 p.p. za tri sezone), a ostali klubovi su stabilni | ciljane mere u dva kluba, ne opšta mera za ligu |
| Prihod po gledaocu je stabilan (Bura oko 9,5 €, Maestral oko 8,7 €), pad prihoda dolazi od publike, a ne od cene | ne snižavati cene kao lek; raditi na dolascima |
| Morača i Rumija rastu uz istu cenu | proučiti šta rade drugačije i preneti na klubove u padu |
| Plan prihoda je ostvaren **92,8%** (Bura 75%, Maestral 77%, Trebević 88%, Morača 105%, Rumija 119%) | revidirati plan klubovima čiji su planovi nerealni u oba smera |
| Dostizanje 60% popunjenosti vredi oko **2,3 M€** (najviše Vodno, Niš, Bura, Maestral, Šumadinac, Pohorje) | prioritet za podršku klubovima sa najvećim jazom |
| Forma, zvezde, praznici i termin ne objašnjavaju posećenost | uzroke tražiti na terenu (ankete, konkurencija); prvo pilot promene termina |
| Efikasnost igrača ne zavisi od starosti; uloge se ne poklapaju sa pozicijama | skauting i podela minuta prema ulozi, ne prema poziciji |

## 9. Ograničenja

- Analiza je opservaciona: korelacija nije uzročnost.
- Podaci počinju u januaru 2023. (sezona 2022/23 je nepotpuna), a završavaju krajem 2025. (sezona 2025/26 ima samo prvi deo), pa se zbirovi po sezonama ne porede; koriste se odnosi i proseci po utakmici.
- Svaki klub uvek igra istog dana u nedelji, pa se uticaj dana ne može testirati iz ovih podataka.
- Uzroci promena posećenosti verovatno leže izvan skupa podataka (konkurencija, marketing, ekonomska situacija).

---

## Kako pokrenuti

**KT1:** otvoriti `KT1_SQL.sql` u SSMS-u (baza `Chinook`), izveštaje otvoriti u Report Builder-u.

**KT2 – Power BI:** otvoriti `.pbix` u Power BI Desktop-u.

**KT2 – Python:** Python 3.14, biblioteke `pandas numpy matplotlib seaborn scipy statsmodels openpyxl`.
```
pip install pandas numpy matplotlib seaborn scipy statsmodels openpyxl
```
Sveska i folder `kosarka/podaci/` treba da budu na očekivanim putanjama (`kosarka/podaci/<tabela>.csv`). Izvršavanje: **Restart & Run All**.

## Kontrolne vrednosti (za proveru)

| | Sve utakmice | Regularni deo lige |
|---|---|---|
| Broj utakmica | 747 | 728 |
| Prihod | 24.515.602 € | 20.416.138 € |
| Prosečna posećenost | 3.062 | 2.910 |
| Popunjenost | 55,7% | 54,0% |
| Prihod po gledaocu | 10,90 € | 9,80 € |

Planirani prihod: 21.993.000 €; ostvarenje plana 92,8%. Igrači (bez filtera): 292 igrača, 6,41 poena po utakmici, 0,41 poena po minutu, TS 59,0%.
