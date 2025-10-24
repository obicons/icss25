all: Main

FSTAR_ML=${FSTAR_HOME}/lib

Main: out/libDyn.cmxa out/libTest2.cmxa out/libHidden.cmxa out/libP.cmxa out/Ex.ml out/libModbus.cmxa
	OCAMLPATH="${FSTAR_ML}:${OCAMLPATH}" ocamlfind opt -thread -package batteries -package fstar.lib -linkpkg libP.cmxa -linkpkg libHidden.cmxa  -linkpkg libModbus.cmxa -linkpkg libTest2.cmxa -linkpkg libDyn.cmxa -I out/ -linkpkg out/Ex.ml -o Main 

out/libModbus.cmxa: out/Modbus.ml out/libP.cmxa out/libTest2.cmxa out/libHidden.cmxa out/libP.cmxa
	OCAMLPATH="${FSTAR_ML}:${OCAMLPATH}" ocamlfind opt -thread -c -package batteries -package fstar.lib -linkpkg libP.cmxa -linkpkg libTest2.cmxa -linkpkg libHidden.cmxa -I out/ out/Modbus.ml -o out/Modbus.cmx
	OCAMLPATH="${FSTAR_ML}:${OCAMLPATH}" ocamlfind opt -thread  -package batteries -package fstar.lib -a -o out/libModbus.cmxa out/Modbus.cmx

out/libTest2.cmxa: out/Test2.ml out/libHidden.cmxa
	OCAMLPATH="${FSTAR_ML}:${OCAMLPATH}" ocamlfind opt -thread -c -package batteries -package fstar.lib -linkpkg libHidden.cmxa -I out/ out/Test2.ml -o out/Test2.cmx
	OCAMLPATH="${FSTAR_ML}:${OCAMLPATH}" ocamlfind opt -thread  -package batteries -package fstar.lib -a -o out/libTest2.cmxa out/Test2.cmx

out/libDyn.cmxa: out/Dyn.ml out/libTest2.cmxa
	OCAMLPATH="${FSTAR_ML}:${OCAMLPATH}" ocamlfind opt -thread -c -package batteries -package fstar.lib -linkpkg libHidden.cmxa -linkpkg libTest2.cmxa -I out/  out/Dyn.ml -o out/Dyn.cmx
	OCAMLPATH="${FSTAR_ML}:${OCAMLPATH}" ocamlfind opt -thread  -package batteries -package fstar.lib  -a -o out/libDyn.cmxa out/Dyn.cmx

out/lib%.cmxa: out/%.ml
	OCAMLPATH="${FSTAR_ML}:${OCAMLPATH}" ocamlfind opt -thread  -c -package batteries -package fstar.lib $< -o out/$*.cmx
	OCAMLPATH="${FSTAR_ML}:${OCAMLPATH}" ocamlfind opt -thread  -package batteries -package fstar.lib  -a -o $@ out/$*.cmx

out/%.ml: %.fst
	fstar.exe --codegen OCaml --extract $* --odir out $^

.PRECIOUS: out/%.ml

.PHONY: clean
clean:
	rm -fr out
	rm -f Main
