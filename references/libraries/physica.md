# Physica (`@preview/physica:0.9.8`)

Use for Dirac bra-ket notation, expectation values, and partial derivatives.

```typst
#import "@preview/physica:0.9.8": ket, bra, braket, ketbra, expval, pdv, grad
$ ket(psi), quad bra(phi), quad braket(phi, psi) $
$ ketbra(psi, phi), quad expval(H) = a $
$ pdv(f, x), quad grad f $
```

- `braket` is an inner product; `ketbra` is an outer product.
- Use selective imports or a module alias to avoid name collisions.
- Docs: [Physica v0.9.8](https://github.com/Leedehai/typst-physics/blob/v0.9.8/README.md).
