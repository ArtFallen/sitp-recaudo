package com.artfallen.sitp.recaudo.common;
import java.sql.SQLException;
import java.util.Map;
import org.springframework.dao.DataAccessException;
import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.http.*;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.server.ResponseStatusException;

@RestControllerAdvice
public class ApiErrorHandler {
    @ExceptionHandler(EmptyResultDataAccessException.class)
    public ResponseEntity<Map<String,String>> noEncontrado(){return error(404,"Recurso inexistente");}
    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<Map<String,String>> estado(ResponseStatusException e){return error(e.getStatusCode().value(),e.getReason()==null?"Solicitud rechazada":e.getReason());}
    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<Map<String,String>> invalido(MethodArgumentNotValidException e){return error(400,"Campos invalidos o faltantes");}
    @ExceptionHandler(DataAccessException.class)
    public ResponseEntity<Map<String,String>> sql(DataAccessException e){
        for(Throwable t=e;t!=null;t=t.getCause()){
            if(t instanceof SQLException s){
                String state=s.getSQLState();
                if("45000".equals(state)) return error(422,s.getMessage());
                if(state!=null && state.startsWith("23")) return error(409,"Conflicto de integridad referencial o clave duplicada");
            }
        }
        return error(500,"No fue posible completar la operacion en la base de datos");
    }
    private ResponseEntity<Map<String,String>> error(int status,String mensaje){return ResponseEntity.status(status).body(Map.of("error",mensaje));}
}
