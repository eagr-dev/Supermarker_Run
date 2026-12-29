using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public class Manos_Rapidas : Interfaz_PowerUp
{
    private readonly float porcentaje_velocidad_dejar_objetos = 0.50f;

    public override void Efecto()
    {
        RP = FindFirstObjectByType<Repartir_power>();
        RP.Set_Enum(Repartir_power.Power_Up.NINGUNO);
    }

    public override T Get_Efecto<T>()
    {
        return (T)(object)porcentaje_velocidad_dejar_objetos;
    }

    public override void ReiniciarClase()
    {
        return;
    }

    public override void Set_Descripcion_Nombre()
    {
        SetTextIdioma();
    }

    protected override void SetTextIdioma()
    {
        switch(Idioma.GetLengua())
        {
            case Idioma.Lengua.INGLES:
                nombre = "Quick Hands";
                descripcion = "Place objects 50% faster.";
                break;
            case Idioma.Lengua.ESPANIOL:
                nombre = "Manos rapidas";
                descripcion = "Coloca objetos un 50% más rápido.";
                break;
            case Idioma.Lengua.PORTUGUES:
                nombre = "Manos está com pressa";
                descripcion = "Coloca objetos un 50% mais rápido.";
                break;
        }
    }
}
