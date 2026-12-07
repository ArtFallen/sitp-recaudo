package com.artfallen.sitp.recaudo.recaudo;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.util.*;
import org.springframework.stereotype.Service;

@Service
public class RecaudoService {
    private final RecaudoRepository repo;
    public RecaudoService(RecaudoRepository repo){this.repo=repo;}
    public List<Map<String,Object>> tarjetas(){return repo.listar("SELECT * FROM vw_saldo_tarjeta ORDER BY tarjeta_id LIMIT 100");}
    public Map<String,Object> saldo(long id){return repo.uno("SELECT * FROM vw_saldo_tarjeta WHERE tarjeta_id=?",id);}
    public List<Map<String,Object>> movimientos(long id){
        saldo(id);
        return repo.listar("SELECT * FROM vw_movimientos_tarjeta WHERE tarjeta_id=? ORDER BY fecha DESC, tipo_movimiento, movimiento_id DESC LIMIT 100",id);
    }
    public Map<String,Object> tarjeta(RecaudoInput.Tarjeta r){return repo.llamar("CALL sp_registrar_tarjeta(?,?,?)",r.numero(),r.tipoTarjetaId(),r.usuarioId());}
    public Map<String,Object> recarga(RecaudoInput.Recarga r){return repo.llamar("CALL sp_registrar_recarga(?,?,?)",r.tarjetaId(),r.puntoRecargaId(),r.monto());}
    public Map<String,Object> validacion(RecaudoInput.Validacion r){return repo.llamar("CALL sp_registrar_validacion(?,?,?)",r.tarjetaId(),r.paradaId(),r.rutaId());}
    public List<Map<String,Object>> demanda(LocalDate dia,int limite){
        return repo.listar("SELECT * FROM vw_demanda_diaria_parada WHERE dia=? ORDER BY validaciones DESC, parada_origen LIMIT ?",java.sql.Date.valueOf(dia),Math.max(1,Math.min(100,limite)));
    }
    public Map<String,Object> tipoCobro(RecaudoInput.TipoCobro r){
        return repo.uno("SELECT fn_tipo_cobro(?,?,?,?) AS tipo_cobro",r.fechaAnterior()==null?null:Timestamp.valueOf(r.fechaAnterior()),r.tipoAnterior(),Timestamp.valueOf(r.fecha()),r.ventanaMin());
    }
    public Map<String,Object> valorCobro(RecaudoInput.ValorCobro r){return repo.uno("SELECT fn_valor_cobro(?,?,?) AS valor_cobrado",r.pleno(),r.transbordo(),r.tipo());}
    public List<Map<String,Object>> tipos(){return repo.listar("SELECT id,codigo,nombre,requiere_usuario FROM tipo_tarjeta ORDER BY id");}
    public List<Map<String,Object>> puntos(){return repo.listar("SELECT id,codigo,nombre FROM punto_recarga WHERE activo=TRUE ORDER BY id LIMIT 100");}
    public List<Map<String,Object>> paradas(){return repo.listar("SELECT id,codigo,nombre,tipo FROM parada WHERE activa=TRUE ORDER BY id LIMIT 100");}
    public List<Map<String,Object>> rutas(){return repo.listar("SELECT id,codigo,nombre,componente FROM ruta WHERE activa=TRUE ORDER BY id LIMIT 100");}
}
