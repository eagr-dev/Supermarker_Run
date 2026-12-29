using UnityEngine;

public class Anti_Derrapante : Interfaz_PowerUp
{
    sbyte conteo = 4;
    public override void Efecto()
    {
        if(conteo > 0)//Aqui ya se acabo el efecto
        {
            conteo--;
            Debug.Log($"Anti derrapante usado quedan {conteo}");
            return;
        }
        RP = FindFirstObjectByType<Repartir_power>();
        RP.Set_Enum(Repartir_power.Power_Up.NINGUNO);
    }

    public override T Get_Efecto<T>()
    {
        return (T)(object)new System.Tuple<bool, bool, int>(conteo > 0, conteo - 1 > 0, 
            conteo - 1);
    }

    public override void ReiniciarClase()
    {
        conteo = 4;
    }

    public override void Set_Descripcion_Nombre()
    {
        SetTextIdioma();
    }

    protected override void SetTextIdioma()
    {
        switch (Idioma.GetLengua())
        {
            case Idioma.Lengua.INGLES:
                nombre = "Anti Derrapante";
                descripcion = "Evita resbalarte por 3 veces.";
                break;
            case Idioma.Lengua.ESPANIOL:
                nombre = "Anti Derrapante";
                descripcion = "Evita resbalarte por 3 veces.";
                break;
            case Idioma.Lengua.PORTUGUES:
                nombre = "Anti Derrapante";
                descripcion = "Evita resbalarte por 3 veces.";
                break;
        }
    }

}
