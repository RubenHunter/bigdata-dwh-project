Opdracht 1 Rubriek



#### -- SAMEN

*Samen ERD*: *Meets*

&nbsp;	Probleem:



 	oplossing: id naamgeving verandering naar factTreasureFoundId





#### -- S1

**Bronanalyse:** *Nearly Meets*

&nbsp;	Probleem: Geen 2 extra Queries, source = welke gegevens uit operationeel db nodig om waarde terug te vinden; welke Velden nodig. Geen overbodige sources opnemen. 

datumDim = scd type 0?, meer data in dimdate zoals bvb dag van de week(maandag,dinsdag etc. + ook getal), is het weekenddag etc?.



&nbsp;	oplossing:



**Dimensies**: *Nearly Meets*

 	Probleem: dimSeasons=geen Hemisphere column. hemisphere krijg je door longitude etc. te nemen.

Rommel dat niet te maken hebben met dimensie inladen mogen niet in Dimjob staan.

 	oplossing:





**Koppeling** **Feit**: *Nearly Meets*

 	Probleem: nooit info nemen van een bestaande dimensie, moet van bron komen



 	oplossing:





**Technische** **vereisten** **DWH**: *Meets*

 	Probleem:



 	oplossing:





**Project Management**: *Meets*

 	Probleem:



 	oplossing:





#### -- S2

**Bronanalyse**: *Nearly* *Meets*

 	Probleem: Geen 2 extra Queries



 	oplossing:





**Dimensies:** *Nearly Meets*

 	Probleem: sommige data niet ingeladen/berekent: zoals nrstages moet je zoeken in stages table op ids.

dimUser: Alle versies moeten verandert worden als een scd1 verandert in table dat scd2 Velden heeft.

dimTreasureType: geen FK gebruiken, DimTreasureType!=DimTruesure. size moet er ook nog in. Size = aantalStages dat een treasure heft, container groote maakt niet uit.

terrain in nummers is niet handig voor rapportages, descriptionveld toevoegen.de nummers zeggen niets tegen de gebruiker. mapping beschrijving staat in opdracht, beide nummer en description string bijhouden.

DimUser initial en increment. isCurrent moet niet. SCD2 Velden: dedicator,adress,experiencelevel. Operationele databank ziet GEEN historiek. historiek wordt pas bijgehouden in de warehouse.

incremental run scd 2 aanhouden?

 	oplossing:





**Koppeling Feit:** *Nearly Meets*

 	Probleem:



 	oplossing:





**Technische vereisten DWH**: *Meets*

 	Probleem:



 	oplossing:





**Project Management:** *Meets*

 	Probleem:



 	oplossing:



