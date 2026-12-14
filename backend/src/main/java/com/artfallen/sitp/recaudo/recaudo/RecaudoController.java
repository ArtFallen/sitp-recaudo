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
    // GET /api/tarjetas: lista las tarjetas con su saldo (vw_saldo_tarjeta).
    @GetMapping("/tarjetas") public List<Map<String,Object>> tarjetas(){return service.tarjetas();}
    // GET /api/tarjetas/{id}/saldo: saldo de una tarjeta (vw_saldo_tarjeta).
    @GetMapping("/tarjetas/{id}/saldo") public Map<String,Object> saldo(@PathVariable long id){return service.saldo(id);}
    // GET /api/tarjetas/{id}/movimientos: recargas y viajes (vw_movimientos_tarjeta).
    @GetMapping("/tarjetas/{id}/movimientos") public List<Map<String,Object>> movimientos(@PathVariable long id){return service.movimientos(id);}
    // POST /api/tarjetas: crea una tarjeta (sp_registrar_tarjeta).
    @PostMapping("/tarjetas") @ResponseStatus(HttpStatus.CREATED)
    public Map<String,Object> tarjeta(@Valid @RequestBody RecaudoInput.Tarjeta r){return service.tarjeta(r);}
    // POST /api/recargas: recarga una tarjeta (sp_registrar_recarga).
    @PostMapping("/recargas") @ResponseStatus(HttpStatus.CREATED)
    public Map<String,Object> recarga(@Valid @RequestBody RecaudoInput.Recarga r){return service.recarga(r);}
    // POST /api/validaciones: registra un viaje y lo cobra (sp_registrar_validacion).
    @PostMapping("/validaciones") @ResponseStatus(HttpStatus.CREATED)
    public Map<String,Object> validacion(@Valid @RequestBody RecaudoInput.Validacion r){return service.validacion(r);}
    // GET /api/analitica/demanda: estaciones con mas validaciones en un dia (vw_demanda_diaria_parada).
    @GetMapping("/analitica/demanda") public List<Map<String,Object>> demanda(
        @RequestParam @DateTimeFormat(iso=DateTimeFormat.ISO.DATE) LocalDate dia,
        @RequestParam(defaultValue="10") int limite){return service.demanda(dia,limite);}
    // POST /api/tarifas/tipo-cobro: dice si es pleno o transbordo (fn_tipo_cobro).
    @PostMapping("/tarifas/tipo-cobro") public Map<String,Object> tipoCobro(@Valid @RequestBody RecaudoInput.TipoCobro r){return service.tipoCobro(r);}
    // POST /api/tarifas/valor-cobro: dice cuanto se cobra (fn_valor_cobro).
    @PostMapping("/tarifas/valor-cobro") public Map<String,Object> valorCobro(@Valid @RequestBody RecaudoInput.ValorCobro r){return service.valorCobro(r);}
    // GET /api/tipos-tarjeta: tipos de tarjeta.
    @GetMapping("/tipos-tarjeta") public List<Map<String,Object>> tipos(){return service.tipos();}
    // GET /api/puntos-recarga: puntos de recarga activos.
    @GetMapping("/puntos-recarga") public List<Map<String,Object>> puntos(){return service.puntos();}
    // GET /api/paradas: paradas activas.
    @GetMapping("/paradas") public List<Map<String,Object>> paradas(){return service.paradas();}
    // GET /api/rutas: rutas activas.
    @GetMapping("/rutas") public List<Map<String,Object>> rutas(){return service.rutas();}
}
