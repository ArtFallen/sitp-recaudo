package com.artfallen.sitp.recaudo.recaudo;

import java.sql.*;
import java.util.*;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.PreparedStatementCreator;
import org.springframework.jdbc.core.PreparedStatementCallback;
import org.springframework.jdbc.core.ColumnMapRowMapper;
import org.springframework.stereotype.Repository;

@Repository
public class RecaudoRepository {
    private final JdbcTemplate jdbc;
    public RecaudoRepository(JdbcTemplate jdbc){this.jdbc=jdbc;}
    public List<Map<String,Object>> listar(String sql,Object... args){return jdbc.queryForList(sql,args);}
    public Map<String,Object> uno(String sql,Object... args){return jdbc.queryForMap(sql,args);}

    // No @Transactional: cada CALL controla START TRANSACTION/COMMIT/ROLLBACK en MySQL.
    public Map<String,Object> llamar(String sql,Object... args){
        PreparedStatementCreator creator = con -> {
            PreparedStatement cs=con.prepareStatement(sql);
            for(int i=0;i<args.length;i++){
                if(args[i]==null) cs.setNull(i+1,Types.BIGINT);
                else cs.setObject(i+1,args[i]);
            }
            return cs;
        };
        PreparedStatementCallback<Map<String,Object>> callback = cs -> {
            boolean result=cs.execute();
            Map<String,Object> row=null;
            while(true){
                if(result){
                    try(ResultSet rs=cs.getResultSet()){
                        if(row==null && rs.next()) row=new ColumnMapRowMapper().mapRow(rs,0);
                    }
                } else if(cs.getUpdateCount()==-1) break;
                result=cs.getMoreResults();
            }
            if(row==null) throw new SQLException("El procedimiento no devolvio un resultado");
            return row;
        };
        return jdbc.execute(creator,callback);
    }
}
