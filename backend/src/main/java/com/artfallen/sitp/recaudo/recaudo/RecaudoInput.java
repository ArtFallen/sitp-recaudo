package com.artfallen.sitp.recaudo.recaudo;
import jakarta.validation.constraints.*;
import java.math.BigDecimal;
import java.time.LocalDateTime;
public final class RecaudoInput {
    private RecaudoInput() {}
    public record Tarjeta(@NotBlank @Size(max=64) String numero,
        @NotNull @Positive Long tipoTarjetaId, @Positive Long usuarioId) {}
    public record Recarga(@NotNull @Positive Long tarjetaId, @NotNull @Positive Long puntoRecargaId,
        @NotNull @Digits(integer=10,fraction=2) BigDecimal monto) {}
    public record Validacion(@NotNull @Positive Long tarjetaId, @NotNull @Positive Long paradaId,
        @Positive Long rutaId) {}
    public record TipoCobro(LocalDateTime fechaAnterior,
        @Pattern(regexp="PLENO|TRANSBORDO") String tipoAnterior,
        @NotNull LocalDateTime fecha, @NotNull @PositiveOrZero Integer ventanaMin) {}
    public record ValorCobro(@NotNull @Digits(integer=10,fraction=2) BigDecimal pleno,
        @NotNull @Digits(integer=10,fraction=2) BigDecimal transbordo,
        @NotBlank @Pattern(regexp="PLENO|TRANSBORDO") String tipo) {}
}
