package com.artfallen.sitp.recaudo.usuario;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.http.*;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController @RequestMapping("/api/usuarios")
public class UsuarioController {
    private final UsuarioRepository repo;
    public UsuarioController(UsuarioRepository repo){this.repo=repo;}
    // GET /api/usuarios: lista los usuarios por paginas (ORM).
    @GetMapping public List<Usuario> listar(@RequestParam(defaultValue="0") int pagina,
            @RequestParam(defaultValue="50") int limite) {
        return repo.findAll(PageRequest.of(Math.max(0,pagina), Math.max(1,Math.min(100,limite)), Sort.by("id"))).getContent();
    }
    // GET /api/usuarios/{id}: busca un usuario; si no existe responde 404 (ORM).
    @GetMapping("/{id}") public Usuario obtener(@PathVariable Long id){
        return repo.findById(id).orElseThrow(()->new ResponseStatusException(HttpStatus.NOT_FOUND,"Usuario inexistente"));
    }
    // POST /api/usuarios: crea un usuario (ORM).
    @PostMapping @ResponseStatus(HttpStatus.CREATED)
    public Usuario crear(@Valid @RequestBody UsuarioInput input){return repo.saveAndFlush(new Usuario(input));}
    // PUT /api/usuarios/{id}: edita un usuario (ORM).
    @PutMapping("/{id}") public Usuario editar(@PathVariable Long id,@Valid @RequestBody UsuarioInput input){
        Usuario u=obtener(id); u.actualizar(input); return repo.saveAndFlush(u);
    }
    // DELETE /api/usuarios/{id}: borra un usuario (ORM).
    @DeleteMapping("/{id}") @ResponseStatus(HttpStatus.NO_CONTENT)
    public void eliminar(@PathVariable Long id){repo.delete(obtener(id)); repo.flush();}
}
