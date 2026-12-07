package com.artfallen.sitp.recaudo.recaudo;
import jakarta.validation.Valid;
import java.time.LocalDate;
import java.util.*;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

@RestController @RequestMapping("/api")
public class RecaudoController {
    private final RecaudoService service;
    public RecaudoController(RecaudoService service){this.service=service;}
    @GetMapping("/tarjetas") public List<Map<String,Object>> tarjetas(){return service.tarjetas();}
    @GetMapping("/tarjetas/{id}/saldo") public Map<String,Object> saldo(@PathVariable long id){return service.saldo(id);}
    @GetMapping("/tarjetas/{id}/movimientos") public List<Map<String,Object>> movimientos(@PathVariable long id){return service.movimientos(id);}
    @PostMapping("/tarjetas") @ResponseStatus(HttpStatus.CREATED)
    public Map<String,Object> tarjeta(@Valid @RequestBody RecaudoInput.Tarjeta r){return service.tarjeta(r);}
    @PostMapping("/recargas") @ResponseStatus(HttpStatus.CREATED)
    public Map<String,Object> recarga(@Valid @RequestBody RecaudoInput.Recarga r){return service.recarga(r);}
    @PostMapping("/validaciones") @ResponseStatus(HttpStatus.CREATED)
    public Map<String,Object> validacion(@Valid @RequestBody RecaudoInput.Validacion r){return service.validacion(r);}
    @GetMapping("/analitica/demanda") public List<Map<String,Object>> demanda(
        @RequestParam @DateTimeFormat(iso=DateTimeFormat.ISO.DATE) LocalDate dia,
        @RequestParam(defaultValue="10") int limite){return service.demanda(dia,limite);}
    @PostMapping("/tarifas/tipo-cobro") public Map<String,Object> tipoCobro(@Valid @RequestBody RecaudoInput.TipoCobro r){return service.tipoCobro(r);}
    @PostMapping("/tarifas/valor-cobro") public Map<String,Object> valorCobro(@Valid @RequestBody RecaudoInput.ValorCobro r){return service.valorCobro(r);}
    @GetMapping("/tipos-tarjeta") public List<Map<String,Object>> tipos(){return service.tipos();}
    @GetMapping("/puntos-recarga") public List<Map<String,Object>> puntos(){return service.puntos();}
    @GetMapping("/paradas") public List<Map<String,Object>> paradas(){return service.paradas();}
    @GetMapping("/rutas") public List<Map<String,Object>> rutas(){return service.rutas();}
}
