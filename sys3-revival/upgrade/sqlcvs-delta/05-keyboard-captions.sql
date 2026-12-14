-- 05-keyboard-captions.sql  (OMB, 2026-12-13)
-- Bug: setup wizard Location/City screens show no digits on the on-screen keyboard.
-- Cause: key captions are two lines ("!" CRLF "1"); Splitter/TextWrapper.cpp Wrap() drops any
--   line that does not fit the key height ("if (lastY + WW.second >= Height) break;"), so only the
--   first line (the shifted symbol) is drawn and the digit is never visible.
-- Fix: put the unshifted character on the first line. Typed characters are unchanged.
-- Orbiter must be regenerated with the cache ignored afterwards: OrbiterGen -d <orbiter> -r ...
UPDATE Text_LS
   SET Description = CONCAT(TRIM(TRAILING '\r' FROM SUBSTRING_INDEX(Description,'\n',-1)), '\n',
                            TRIM(TRAILING '\r' FROM SUBSTRING_INDEX(Description,'\n',1)))
 WHERE FK_Text IN (742,743,744,745,746,747,748,749,750,751,752,753,754,755,2117,2118,2119,2121,2122,2123,2124)
   AND Description LIKE '%\n%';
-- Rollback: restore the rows from a backup dump of Text_LS for the same FK_Text list.
