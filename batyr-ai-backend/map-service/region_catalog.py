from catalog_britain_eng_east import BRITAIN_ENG_EAST
from catalog_britain_eng_london import BRITAIN_ENG_LONDON
from catalog_britain_eng_mid import BRITAIN_ENG_MID
from catalog_britain_eng_north_a import BRITAIN_ENG_NORTH_A
from catalog_britain_eng_north_b import BRITAIN_ENG_NORTH_B
from catalog_britain_eng_south import BRITAIN_ENG_SOUTH
from catalog_britain_ni2 import BRITAIN_NI2
from catalog_britain_scot import BRITAIN_SCOT
from catalog_britain_wales_ni import BRITAIN_NI, BRITAIN_WALES
from catalog_russia_a import RUSSIA_A
from catalog_russia_b import RUSSIA_B
from catalog_russia_c import RUSSIA_C
from catalog_russia_d import RUSSIA_D
from catalog_russia_e import RUSSIA_E

CATALOGS = {
    "ru": {
        **RUSSIA_A,
        **RUSSIA_B,
        **RUSSIA_C,
        **RUSSIA_D,
        **RUSSIA_E,
    },
    "en": {
        **BRITAIN_SCOT,
        **BRITAIN_WALES,
        **BRITAIN_NI,
        **BRITAIN_NI2,
        **BRITAIN_ENG_SOUTH,
        **BRITAIN_ENG_LONDON,
        **BRITAIN_ENG_MID,
        **BRITAIN_ENG_NORTH_A,
        **BRITAIN_ENG_NORTH_B,
        **BRITAIN_ENG_EAST,
    },
}
