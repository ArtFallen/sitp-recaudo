package com.artfallen.sitp.recaudo.usuario;
import jakarta.validation.constraints.*;
public record UsuarioInput(
    @NotBlank @Size(max=12) String tipoDocumento,
    @NotBlank @Size(max=30) String numeroDocumento,
    @NotBlank @Size(max=100) String nombres,
    @NotBlank @Size(max=100) String apellidos,
    @Email @Size(max=254) String correo
) {}
