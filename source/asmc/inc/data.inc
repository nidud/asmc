; DATA.INC--
;
; Copyright (c) The Asmc Contributors. All rights reserved.
; Consult your license regarding permissions and restrictions.
;
ifndef _DATA_
define _DATA_

data_dir proto __ccall :int_t, :token_t, :asym_t
InitStructuredVar proto __ccall :int_t, :token_t, :asym_t, :expr_t, :asym_t

endif

