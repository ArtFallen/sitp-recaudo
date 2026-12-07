package com.artfallen.sitp.recaudo.usuario;

import jakarta.persistence.*;

@Entity
@Table(name="usuario")
public class Usuario {
    @Id @GeneratedValue(strategy=GenerationType.IDENTITY)
    private Long id;
    @Column(name="tipo_documento", nullable=false, length=12) private String tipoDocumento;
    @Column(name="numero_documento", nullable=false, length=30) private String numeroDocumento;
    @Column(nullable=false, length=100) private String nombres;
    @Column(nullable=false, length=100) private String apellidos;
    @Column(length=254) private String correo;
    protected Usuario() {}
    public Usuario(UsuarioInput input) { actualizar(input); }
    public void actualizar(UsuarioInput input) {
        tipoDocumento=input.tipoDocumento(); numeroDocumento=input.numeroDocumento();
        nombres=input.nombres(); apellidos=input.apellidos(); correo=input.correo();
    }
    public Long getId(){return id;}
    public String getTipoDocumento(){return tipoDocumento;}
    public String getNumeroDocumento(){return numeroDocumento;}
    public String getNombres(){return nombres;}
    public String getApellidos(){return apellidos;}
    public String getCorreo(){return correo;}
}
